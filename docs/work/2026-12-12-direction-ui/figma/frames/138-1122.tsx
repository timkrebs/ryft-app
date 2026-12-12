const assetPathPrefix = "https://www.figma.com/api/mcp/asset/1468266b-ffff-4062-b35a-251a6eea0743";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;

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

export default function ProfileBodyAndBaselines() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="138:1122" data-name="Profile · Body and baselines">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="138:1123" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="138:1124">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="138:1125" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="138:1126" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="138:1138">
        Body and baselines
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="138:1139" data-name="Home indicator" />
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[104px] whitespace-nowrap" data-node-id="138:1140">
        About you
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[156px] left-[14px] overflow-clip rounded-[24px] top-[128px] w-[365px]" data-node-id="138:1141" data-name="About you">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="138:1142">
          Birth year
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="138:1143" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1144" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[296px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="138:1146">
          1994
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[51px] w-[333px]" data-node-id="138:1147" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="138:1148">
          Sex
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="138:1149" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1150" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[329px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[70px] whitespace-nowrap" data-node-id="138:1152">
          Male
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[103px] w-[333px]" data-node-id="138:1153" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="138:1154">
          Weight
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="138:1155" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1156" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[292px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[122px] whitespace-nowrap" data-node-id="138:1158">
          78 kg
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[304px] whitespace-nowrap" data-node-id="138:1159">
        Baselines
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[120px] left-[14px] overflow-clip rounded-[24px] top-[328px] w-[365px]" data-node-id="138:1160" data-name="Baselines">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="138:1161">
          Max heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="138:1162">
          Estimated from your age
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="138:1163" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1164" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[271px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[22px] whitespace-nowrap" data-node-id="138:1166">
          188 bpm
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[59px] w-[333px]" data-node-id="138:1167" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="138:1168">
          Sleep need
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[92px] whitespace-nowrap" data-node-id="138:1169">
          Adjusts as RYFT learns your nights
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[82px]" data-node-id="138:1170" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1171" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[279px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[82px] whitespace-nowrap" data-node-id="138:1173">
          7h 45m
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[456px] w-[349px]" data-node-id="138:1174">
        Used for heart-rate zones, your sleep need and RYFT Age.
      </p>
    </div>
  );
}