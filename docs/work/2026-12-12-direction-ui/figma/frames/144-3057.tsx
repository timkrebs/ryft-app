const assetPathPrefix = "https://www.figma.com/api/mcp/asset/006c640f-2049-4d13-b5d0-564799df2d84";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgEmptyIcon = `${assetPathPrefix}/d04b02f37b534687.svg`;
const imgGroup = `${assetPathPrefix}/6efb653674e31eda.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Health";
};

function TabBar({ className, active = "Health" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:598">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:599" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:600" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:602">
          Today
        </p>
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:603" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:606">
          Train
        </p>
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:607" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:609">
          Fuel
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[222px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:610" data-name="Active" />
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:611" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:613">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:614" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:615" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

export default function HealthEmpty() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:3057" data-name="Health · Empty">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:3058" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:3059">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:3060" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:3061" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="144:3069">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="144:3070" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="144:3071">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="144:3072">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="144:3073">
        Health
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[280px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="144:3074" data-name="Empty">
        <div className="absolute left-[154.5px] size-[56px] top-[34px]" data-node-id="144:3075" data-name="Empty icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgEmptyIcon} />
        </div>
        <div className="absolute left-[170.5px] overflow-clip size-[24px] top-[50px]" data-node-id="144:3076" data-name="Icon/pulse">
          <div className="absolute inset-[30%_10%]" data-node-id="144:3077" data-name="Group">
            <div className="absolute inset-[-9.38%_-4.69%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[183px] not-italic text-[18px] text-[color:var(--carbon,#151515)] text-center top-[104px] whitespace-nowrap" data-node-id="144:3079">
          Your measurements appear here
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[18px] left-[182.5px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] text-center top-[132px] w-[280px]" data-node-id="144:3080">
          After your first night with a device, HRV, resting heart rate and sleep show up.
        </p>
        <a className="absolute bg-[var(--cloud,#f2f2f4)] block cursor-pointer h-[40px] left-[118px] overflow-clip rounded-[20px] top-[184px] w-[129px]" data-node-id="144:3082" data-name="Action Check devices">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[64.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[12px] whitespace-nowrap" data-node-id="144:3081">
            Check devices
          </p>
        </a>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="144:3605" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="144:3607" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="144:3609" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="144:3611" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="144:3613" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}