SUPER CRITICAL: The generated React+Tailwind code MUST be converted to match the target project's technology stack and styling system.
1. Analyze the target codebase to identify: technology stack, styling approach, component patterns, and design tokens
2. Convert React syntax to the target framework/library
3. Transform all Tailwind classes to the target styling system while preserving exact visual design
4. Follow the project's existing patterns and conventions
DO NOT install any Tailwind as a dependency unless the user instructs you to do so.


Node ids have been added to the code as data attributes, e.g. `data-node-id="1:2"`.

These styles are contained in the design: Direction/Label/strong: Font(family: "Inter", style: Semi Bold, size: 13, weight: 600, lineHeight: 100, letterSpacing: 0), Direction/Headline: Font(family: "Inter", style: Semi Bold, size: 18, weight: 600, lineHeight: 100, letterSpacing: 0), Direction/Small: Font(family: "Inter", style: Regular, size: 11, weight: 400, lineHeight: 100, letterSpacing: 0), Direction/Small/medium: Font(family: "Inter", style: Medium, size: 11, weight: 500, lineHeight: 100, letterSpacing: 0).

The generated code contains image and SVG URL constants, e.g. const image = `${assetPathPrefix}/<asset file name>`, where assetPathPrefix is declared once at the top of the code and every asset URL interpolates it. These URLs are temporary download sources and expire after 7 days. Download each asset into the project with curl -L, then replace its URL in the generated code with a reference to the downloaded asset. Never use the temporary URLs as runtime image sources.

https://www.figma.com/api/mcp/asset/a3f98a6e-1dbb-4ecb-abbb-ba3d98ab2f02/8ab359fe69afbbe5.svg