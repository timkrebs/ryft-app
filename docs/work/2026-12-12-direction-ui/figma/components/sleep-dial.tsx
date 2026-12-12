const assetPathPrefix = "https://www.figma.com/api/mcp/asset/c3c22ccd-5676-4f8a-9dea-47e9fef0f0bf";
const imgTrack = `${assetPathPrefix}/f8e769fa0ec05365.svg`;
const imgAsleep = `${assetPathPrefix}/2693176fceffca2d.svg`;
const imgTicks = `${assetPathPrefix}/14a6ecf610401e6b.svg`;
const imgHandleBedtime = `${assetPathPrefix}/46f43189081534e3.svg`;
const imgGroup = `${assetPathPrefix}/820629bc4809f3dd.svg`;
const imgGroup1 = `${assetPathPrefix}/f337cda210c3a927.svg`;

export default function SleepDial({ className }: { className?: string }) {
  return (
    <div className={className || "relative size-[250px]"} data-node-id="138:1857" data-name="Sleep dial">
      <div className="absolute left-0 size-[250px] top-0" data-node-id="138:1858" data-name="Sleep dial">
        <div className="absolute left-0 size-[250px] top-0" data-node-id="138:1859" data-name="Track">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrack} />
        </div>
        <div className="absolute left-0 size-[250px] top-0" data-node-id="138:1861" data-name="Asleep">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAsleep} />
        </div>
        <div className="absolute left-0 size-[250px] top-0" data-node-id="138:1863" data-name="Ticks">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTicks} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[118px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[50px] whitespace-nowrap" data-node-id="138:1888">
          00
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[187px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[119px] whitespace-nowrap" data-node-id="138:1889">
          06
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[119px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[188px] whitespace-nowrap" data-node-id="138:1890">
          12
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[50px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[119px] whitespace-nowrap" data-node-id="138:1891">
          18
        </p>
        <div className="absolute left-[86.19px] size-[30px] top-[2.61px]" data-node-id="138:1892" data-name="Handle Bedtime">
          <div className="absolute inset-[-13.33%_-20%_-26.67%_-20%]">
            <img alt="" className="block max-w-none size-full" src={imgHandleBedtime} />
          </div>
        </div>
        <div className="absolute left-[93.19px] overflow-clip size-[16px] top-[9.61px]" data-node-id="138:1893" data-name="Icon/moon">
          <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="138:1894" data-name="Group">
            <div className="absolute inset-[-6.2%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <div className="absolute left-[217.39px] size-[30px] top-[133.81px]" data-node-id="138:1896" data-name="Handle Wake">
          <div className="absolute inset-[-13.33%_-20%_-26.67%_-20%]">
            <img alt="" className="block max-w-none size-full" src={imgHandleBedtime} />
          </div>
        </div>
        <div className="absolute left-[224.39px] overflow-clip size-[16px] top-[140.81px]" data-node-id="138:1897" data-name="Icon/sun">
          <div className="absolute inset-[12.5%]" data-node-id="138:1898" data-name="Group">
            <div className="absolute inset-[-5.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[72px] not-italic text-[30px] text-[color:var(--carbon,#151515)] top-[99px] tracking-[-0.9px] whitespace-nowrap" data-node-id="138:1901">
          7h 40m
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[125px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[137px] whitespace-nowrap" data-node-id="138:1902">
          asleep
        </p>
      </div>
    </div>
  );
}