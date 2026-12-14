SUPER CRITICAL: The generated React+Tailwind code MUST be converted to match the target project's technology stack and styling system.
1. Analyze the target codebase to identify: technology stack, styling approach, component patterns, and design tokens
2. Convert React syntax to the target framework/library
3. Transform all Tailwind classes to the target styling system while preserving exact visual design
4. Follow the project's existing patterns and conventions
DO NOT install any Tailwind as a dependency unless the user instructs you to do so.


Node ids have been added to the code as data attributes, e.g. `data-node-id="1:2"`.

These styles are contained in the design: Direction/Body/L medium: Font(family: "Inter", style: Medium, size: 15, weight: 500, lineHeight: 100, letterSpacing: 0), Direction/Caption: Font(family: "Inter", style: Regular, size: 12, weight: 400, lineHeight: 100, letterSpacing: 0).

The generated code contains image and SVG URL constants, e.g. const image = `${assetPathPrefix}/<asset file name>`, where assetPathPrefix is declared once at the top of the code and every asset URL interpolates it. These URLs are temporary download sources and expire after 7 days. Download each asset into the project with curl -L, then replace its URL in the generated code with a reference to the downloaded asset. Never use the temporary URLs as runtime image sources.

https://www.figma.com/api/mcp/asset/22161f6e-4431-42ab-8a9f-6c739ee257e7/4daa5043e72690cf.svg
https://www.figma.com/api/mcp/asset/22161f6e-4431-42ab-8a9f-6c739ee257e7/5c31fa1a8c1089ec.svg