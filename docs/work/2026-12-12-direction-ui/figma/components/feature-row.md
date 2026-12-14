SUPER CRITICAL: The generated React+Tailwind code MUST be converted to match the target project's technology stack and styling system.
1. Analyze the target codebase to identify: technology stack, styling approach, component patterns, and design tokens
2. Convert React syntax to the target framework/library
3. Transform all Tailwind classes to the target styling system while preserving exact visual design
4. Follow the project's existing patterns and conventions
DO NOT install any Tailwind as a dependency unless the user instructs you to do so.


Node ids have been added to the code as data attributes, e.g. `data-node-id="1:2"`.

These styles are contained in the design: Direction/Card title: Font(family: "Inter", style: Semi Bold, size: 15, weight: 600, lineHeight: 100, letterSpacing: 0), Direction/Label/paragraph: Font(family: "Inter", style: Regular, size: 13, weight: 400, lineHeight: 18, letterSpacing: 0).

Component descriptions: The following components have usage descriptions or documentation links defined in Figma. These descriptions provide important context about the intended usage, best practices, and any constraints for each component. Follow these guidelines when implementing or using these components.

## Feature row
**Node ID:** 157:1780

One entry of the What's new sheet: icon, title, one or two lines of text.

The generated code contains image and SVG URL constants, e.g. const image = `${assetPathPrefix}/<asset file name>`, where assetPathPrefix is declared once at the top of the code and every asset URL interpolates it. These URLs are temporary download sources and expire after 7 days. Download each asset into the project with curl -L, then replace its URL in the generated code with a reference to the downloaded asset. Never use the temporary URLs as runtime image sources.

https://www.figma.com/api/mcp/asset/24205487-0bdd-4a2c-97da-6a3eda634923/43a73f5946e31862.svg