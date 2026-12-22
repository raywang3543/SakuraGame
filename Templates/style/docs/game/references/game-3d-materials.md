# Material design for game models

Start with the approved palette, construction reference and [geometry decisions](game-3d-modeling.md). Define what the player should recognize at a glance. A dark painted chest with a rubber seal and a polished catch needs three distinct responses to a moving highlight.

## 1. Establish material regions

Identify the substrate, coatings, exposed edges, flexible seals, transparent covers and light sources. Separate by visible response and function. A paint boundary can share geometry with the surrounding surface. A separate moving cover can reuse the same finish as its frame.

Make a representative sample containing a broad plane, a curved edge and a joint. Compare it under neutral light and the brightest and darkest intended scenes. Resolve base response before introducing dirt, labels or wear.

## 2. Build the surface in layers

For a metallic and roughness workflow, assign each signal a clear job. Preserve the chosen style when using a simplified or hand-painted response.

| Signal | Decision | Failure to catch |
| --- | --- | --- |
| Base color | Set the diffuse color of nonmetals or reflection tint of bare metal | Directional highlights or shadows that remain fixed as the asset turns |
| Metallic | Distinguish exposed metal from dielectric coatings, wood, leather and rubber | Paint inherits metallic behavior from the substrate |
| Roughness | Control highlight spread using finish, polishing, abrasion and handling | Every surface looks equally glossy or equally chalky |
| Normal and relief | Combine structural detail with smaller grain at consistent scale | Reversed relief, excessive noise or visible seams |
| Occlusion | Support stable cavities without darkening movable contacts permanently | A lid shadow remains on the open chest |
| Emission and coverage | Define active indicators and cutout or translucent regions | Glare hides the state or distant edges disappear |

Record texture meanings, color encoding and channel assignments together. In a common color workflow, base color and emissive RGB use sRGB encoding while roughness, metallic, normal vectors and occlusion use linear data. Verify opacity separately from color. The [material encoding specification](https://github.com/KhronosGroup/glTF/blob/main/specification/2.0/Specification.adoc#materials) gives one concrete convention. Confirm the delivery convention before combining channels.

## 3. Tell a consistent wear story

1. Set clean materials and broad color hierarchy. Inspect the object at play size beside the character and neighboring assets.
2. Add manufacturing variation such as grain direction, seams, machining or weave. Maintain world scale across parts and repeated units.
3. Use [baked masks](game-3d-baking.md) as candidates for wear. Select edges that receive contact. Keep sheltered edges quieter. Check the direction of water, dust and repeated handling.
4. Add scratches, chips and fine grain last. Reduce features that shimmer, disappear under compression or compete with interactive markings.

On the chest, repeated contact can polish the handle and latch tongue. A chip can expose metal below painted steel. The protected seal stays matte and the interior remains less weathered. Keep the lock symbol legible with the indicator off. Test locked, released and open states against the same lighting.

## 4. Adapt to style and repetition

For painted or faceted art, preserve designed value groups, graphic edge accents and intentional plane breaks. Decide which painted shadows remain convincing through the allowed rotation. Keep broad hue and silhouette relationships when simplifying away fine texture. For repeated modules, vary material placement while keeping grain scale and shared borders consistent.

Use a shared material family where response and rendering needs match. Reserve unique regions for identifying details. Evaluate texture memory, additional surface passes and overlapping transparent layers in the busiest view.

## 5. Review the finished material

Compare neutral shading, base color alone and full response under a moving light. If a seam survives with the normal detail removed, inspect the geometry, UV direction and color first. If a defect appears only as textures shrink, inspect borders, filtering and contrast. Recheck in motion, at contact points and across scene lighting changes.

Hand off the material regions, map meanings, shared surfaces, allowed variations and all state changes for [model review](game-3d-model-review.md).
