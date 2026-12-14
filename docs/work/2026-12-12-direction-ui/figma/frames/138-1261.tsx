const assetPathPrefix = "https://www.figma.com/api/mcp/asset/2e48fc8c-02d5-4093-be11-d8229b66b13c";
const imgStateOn = `${assetPathPrefix}/3e1218127ebf8f0b.svg`;
const imgStateOff = `${assetPathPrefix}/2213345b8902d137.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;

type ToggleProps = {
  className?: string;
  state?: boolean;
};

function Toggle({ className, state = true }: ToggleProps) {
  const isNotState = !state;
  return (
    <div className={className || "h-[31px] relative w-[51px]"} id={isNotState ? "node-131_727" : "node-131_724"}>
      <div className={`absolute ${isNotState ? "inset-[0_0_-6.45%_-1.96%]" : "inset-[0_-1.96%_-6.45%_0]"}`}>
        <img alt="" className="block max-w-none size-full" src={isNotState ? imgStateOff : imgStateOn} />
      </div>
    </div>
  );
}

type CircleButtonProps = {
  className?: string;
  icon?: "Back";
};

function CircleButton({ className, icon = "Back" }: CircleButtonProps) {
  return (
    <div className={className || "relative size-[40px]"} data-node-id="131:632">
      <div className="absolute left-0 size-[40px] top-0" data-node-id="131:633" data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:634" data-name="Icon/left">
        <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="131:635" data-name="Group">
          <div className="absolute inset-[-6.67%_-13.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
    </div>
  );
}

export default function ProfileNotifications() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="138:1261" data-name="Profile · Notifications">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="138:1262" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="138:1263">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="138:1264" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="138:1265" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="138:1277">
        Notifications
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="138:1278" data-name="Home indicator" />
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[104px] whitespace-nowrap" data-node-id="138:1279">
        Daily
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[120px] left-[14px] overflow-clip rounded-[24px] top-[128px] w-[365px]" data-node-id="138:1280" data-name="Daily">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="138:1281">
          Morning summary
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="138:1282">
          When your scores are ready
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[59px] w-[333px]" data-node-id="138:1283" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[14.5px] w-[51px]" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="138:1287">
          Wind-down reminder
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[92px] whitespace-nowrap" data-node-id="138:1288">
          60 min before bedtime
        </p>
        <Toggle className="absolute h-[31px] left-[300px] top-[74.5px] w-[51px]" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[268px] whitespace-nowrap" data-node-id="138:1292">
        Activity
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[120px] left-[14px] overflow-clip rounded-[24px] top-[292px] w-[365px]" data-node-id="138:1293" data-name="Activity">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="138:1294">
          Workout summary
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="138:1295">
          After a workout is saved
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[59px] w-[333px]" data-node-id="138:1296" data-name="Hairline" />
        <Toggle className="absolute h-[31px] left-[300px] top-[14.5px] w-[51px]" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="138:1300">
          New data
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[92px] whitespace-nowrap" data-node-id="138:1301">
          When your device has synced
        </p>
        <Toggle className="absolute h-[31px] left-[300px] top-[74.5px] w-[51px]" state={false} />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[420px] w-[349px]" data-node-id="138:1305">
        Sounds and banners are managed in iOS Settings.
      </p>
    </div>
  );
}