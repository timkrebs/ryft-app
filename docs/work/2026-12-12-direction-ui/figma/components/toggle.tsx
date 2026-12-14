const assetPathPrefix = "https://www.figma.com/api/mcp/asset/0dc3fce4-800c-4444-ad18-bc3e1702f962";
const imgStateOn = `${assetPathPrefix}/3e1218127ebf8f0b.svg`;
const imgStateOff = `${assetPathPrefix}/2213345b8902d137.svg`;

type ToggleProps = {
  className?: string;
  state?: boolean;
};

export default function Toggle({ className, state = true }: ToggleProps) {
  const isNotState = !state;
  return (
    <div className={className || "h-[31px] relative w-[51px]"} id={isNotState ? "node-131_727" : "node-131_724"}>
      <div className={`absolute ${isNotState ? "inset-[0_0_-6.45%_-1.96%]" : "inset-[0_-1.96%_-6.45%_0]"}`}>
        <img alt="" className="block max-w-none size-full" src={isNotState ? imgStateOff : imgStateOn} />
      </div>
    </div>
  );
}