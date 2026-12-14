const assetPathPrefix = "https://www.figma.com/api/mcp/asset/8ee416cf-9931-435d-ba59-3762022c465a";
const imgGroup = `${assetPathPrefix}/43a73f5946e31862.svg`;
const imgClose = `${assetPathPrefix}/413cf50c711154bd.svg`;
const imgGroup1 = `${assetPathPrefix}/dd5236af0d62b88b.svg`;
const imgGroup2 = `${assetPathPrefix}/1618dc2fb8f92c52.svg`;

export default function AnnouncementCard({ className }: { className?: string }) {
  return (
    <div className={className || "bg-[var(--pure,white)] h-[130px] overflow-clip relative rounded-[24px] w-[365px]"} data-node-id="157:1769" data-name="Announcement card">
      <div className="absolute bg-[var(--volt,#d1fa38)] left-[14px] overflow-clip rounded-[12px] size-[40px] top-[14px]" data-node-id="157:1752" data-name="Icon tile">
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="157:1753" data-name="Icon/sparkle">
          <div className="absolute inset-[15%_12.5%_17.5%_17.5%]" data-node-id="157:1754" data-name="Group">
            <div className="absolute inset-[-5.93%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[66px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[13px] whitespace-nowrap" data-node-id="157:1757">
        New
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[66px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[29px] whitespace-nowrap" data-node-id="157:1758">
        Bedtime and wake
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[18px] left-[66px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[51px] w-[283px]" data-node-id="157:1759">
        Set when you want to go to bed and when you get up, on a single dial.
      </p>
      <div className="absolute left-[323px] size-[28px] top-[12px]" data-node-id="157:1760" data-name="Close">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgClose} />
      </div>
      <div className="absolute left-[329px] overflow-clip size-[16px] top-[18px]" data-node-id="157:1761" data-name="Icon/x">
        <div className="absolute inset-1/4" data-node-id="157:1762" data-name="Group">
          <div className="absolute inset-[-8%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup1} />
          </div>
        </div>
      </div>
      <div className="absolute content-stretch flex gap-[2px] items-center left-[66px] top-[96px]" data-node-id="157:1764" data-name="Link">
        <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[14px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="157:1765">
          Take a look
        </p>
        <div className="overflow-clip relative shrink-0 size-[16px]" data-node-id="157:1766" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="157:1767" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}