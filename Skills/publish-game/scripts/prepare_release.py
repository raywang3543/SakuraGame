#!/usr/bin/env python3
"""Create the deployment record for a new game before it is built."""

import argparse
from pathlib import Path
import sys
import uuid

from publish_game import (
    GAME_TYPES,
    MARKER,
    find_project,
    is_game_slug,
    json_bytes,
    publication_lock,
    read_metadata,
    require_available_release,
    require_unused_path,
    validate_main_bgm,
    write_atomic,
)


def read_plan_metadata(path):
    manifest = read_metadata(path)
    metadata = {}
    for field, source in (('title', 'title'), ('description', 'originalDescription')):
        value = manifest.get(source)
        if not isinstance(value, str) or not value.strip():
            raise ValueError(f'Field {source} in {path} must be a nonempty string.')
        metadata[field] = value.strip()
    dimension = manifest.get('dimension')
    if dimension not in GAME_TYPES:
        raise ValueError(f'The dimension in {path} must be 2d or 3d.')
    metadata['type'] = dimension
    if 'mainBgm' in manifest:
        validate_main_bgm(manifest['mainBgm'])
        metadata['mainBgm'] = manifest['mainBgm']
    return metadata


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('slug', help='Game URL subdirectory for this release')
    parser.add_argument('--game-id', required=True, type=uuid.UUID, help='New UUID for this release')
    parser.add_argument('--workspace', type=Path, default=Path.cwd(), help='Workspace path (defaults to the current directory)')
    args = parser.parse_args()
    if not is_game_slug(args.slug):
        parser.error('Start the game directory name with a lowercase letter. Use only lowercase letters, digits, and hyphens. The name icons is reserved.')

    workspace = args.workspace.resolve()
    project = workspace / 'project'
    record = project / MARKER
    game_id = str(args.game_id)
    try:
        with publication_lock(workspace):
            _, legacy = find_project(workspace)
            require_available_release(workspace, args.slug, game_id)
            require_unused_path(record)
            metadata = {
                'name': args.slug,
                **read_plan_metadata(project / 'plans/manifest.json'),
                'gameId': game_id,
            }
            if legacy:
                metadata['framework'] = 'flame' if metadata['type'] == '2d' else 'flutter_scene'
            write_atomic(record, json_bytes(metadata))
    except (OSError, ValueError, RuntimeError) as error:
        print(f'Failed to create release metadata: {error}', file=sys.stderr)
        return 1
    print(f'Created release record: {record}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
