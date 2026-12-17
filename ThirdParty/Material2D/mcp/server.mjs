import { serveStdio } from '@modelcontextprotocol/server/stdio';
import { createMcpServer } from './index.js';

serveStdio(createMcpServer);
