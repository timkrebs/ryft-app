const assetPathPrefix = "https://www.figma.com/api/mcp/asset/74edfb48-f58d-4db4-a27c-7a4f7ffe3e7e";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgEllipse = `${assetPathPrefix}/778125a9e32f78b5.svg`;
const imgMinutes = `${assetPathPrefix}/b0610978cb8d325e.svg`;
const imgIcon5 = `${assetPathPrefix}/0698e6d3e96ced37.svg`;
const imgDot = `${assetPathPrefix}/f266ad8b0accd3d4.svg`;
const imgIcon6 = `${assetPathPrefix}/ec5d40c43fcf9305.svg`;
const imgIcon7 = `${assetPathPrefix}/8ae87a70c28b66be.svg`;
const imgIcon8 = `${assetPathPrefix}/e15b4c8113a9c517.svg`;
const imgStateDot = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;
const imgTrend = `${assetPathPrefix}/763ed20b8c94e19a.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Train";
};

function TabBar({ className, active = "Train" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:560">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:561" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:562" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:564">
          Today
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[78px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:565" data-name="Active" />
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:566" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[111px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:569">
          Train
        </p>
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:570" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:572">
          Fuel
        </p>
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:573" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:575">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:576" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:577" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

export default function Train() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="116:770" data-name="Train">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="116:771" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="116:772">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="116:773" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="116:774" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="116:780">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="116:781" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="116:782">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="116:783">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="116:784">
        Train
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <div className="absolute bg-[var(--pure,white)] h-[176px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[177.5px]" data-node-id="116:804" data-name="Steps">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="116:805">
          Steps
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] content-stretch flex items-center left-[127px] overflow-clip px-[8px] py-[4px] rounded-[99px] top-[12px]" data-node-id="116:806" data-name="Chip 31%">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[10px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="116:807">
            31%
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[15px] not-italic text-[#151515] text-[36px] top-[41px] tracking-[-1.08px] whitespace-nowrap" data-node-id="124:486">
          3,125
        </p>
        <div className="absolute h-[38px] left-[16px] overflow-clip top-[96px] w-[146px]" data-node-id="116:867" data-name="Progress">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-0 rounded-[5px] top-[14px] w-[146px]" data-node-id="131:498" data-name="Track" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[10px] left-0 rounded-[5px] top-[14px] w-[45px]" data-node-id="131:499" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[150px] whitespace-nowrap" data-node-id="116:898">
          GOAL 10,000
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[176px] left-[201.5px] overflow-clip rounded-[24px] top-[164px] w-[177.5px]" data-node-id="116:899" data-name="Active time">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="116:900">
          Active time
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] content-stretch flex gap-[4px] items-center left-[117px] overflow-clip px-[8px] py-[4px] rounded-[99px] top-[12px]" data-node-id="116:901" data-name="Chip 12%">
          <div className="relative shrink-0 size-[6px]" data-node-id="116:902" data-name="Ellipse">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgEllipse} />
          </div>
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[10px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="116:903">
            12%
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[15px] not-italic text-[#151515] text-[36px] top-[41px] tracking-[-1.08px] whitespace-nowrap" data-node-id="124:487">
          18
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[61px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[63px] whitespace-nowrap" data-node-id="116:932">
          min
        </p>
        <div className="absolute h-[44px] left-[16px] top-[92px] w-[146px]" data-node-id="116:933" data-name="Minutes">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgMinutes} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[150px] whitespace-nowrap" data-node-id="116:946">
          TARGET 150 min
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[172px] left-[14px] overflow-clip rounded-[24px] top-[350px] w-[365px]" data-node-id="116:947" data-name="Today">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="116:948">
          Today
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[348px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="116:949">
          2 activities
        </p>
        <div className="absolute bg-[#ff633421] left-[16px] overflow-clip rounded-[14px] size-[44px] top-[48px]" data-node-id="116:950" data-name="Icon tile">
          <div className="absolute left-[12px] size-[20px] top-[12px]" data-node-id="116:951" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[74px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[51px] whitespace-nowrap" data-node-id="116:953">
          Strength · Upper Body
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[74px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[72px] whitespace-nowrap" data-node-id="116:954">
          18:00 · 55 min · RPE 7
        </p>
        <div className="absolute left-[319px] size-[28px] top-[56px]" data-node-id="116:955" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
        </div>
        <div className="absolute left-[323px] size-[20px] top-[60px]" data-node-id="116:956" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[74px] top-[104px] w-[273px]" data-node-id="116:958" data-name="Rectangle" />
        <div className="absolute bg-[#d1fa386b] left-[16px] overflow-clip rounded-[14px] size-[44px] top-[114px]" data-node-id="116:959" data-name="Icon tile">
          <div className="absolute left-[12px] size-[20px] top-[12px]" data-node-id="116:960" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon7} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[74px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[117px] whitespace-nowrap" data-node-id="116:963">
          Run · 5.0 km
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[74px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[138px] whitespace-nowrap" data-node-id="116:964">
          07:40 · 28 min · 5:36 /km
        </p>
        <div className="absolute left-[327px] size-[20px] top-[126px]" data-node-id="116:965" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon8} />
        </div>
      </a>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[232px] left-[14px] overflow-clip rounded-[24px] top-[532px] w-[365px]" data-node-id="116:967" data-name="Strain performance">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="116:968">
          Strain performance
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] content-stretch flex items-center left-[276px] overflow-clip px-[8px] py-[4px] rounded-[99px] top-[12px]" data-node-id="116:969" data-name="Chip Last 7 days">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[10px] text-[color:var(--carbon,#151515)] text-center whitespace-nowrap" data-node-id="116:970">
            Last 7 days
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[#151515] text-[44px] text-left top-[41px] tracking-[-1.32px] whitespace-nowrap" data-node-id="124:488">
          13.4
        </p>
        <div className="absolute left-[117px] size-[6px] top-[76px]" data-node-id="137:1013" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[127px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-left top-[71px] whitespace-nowrap" data-node-id="116:1012">
          +12% vs. prior 7d
        </p>
        <div className="absolute h-[88px] left-[16px] top-[104px] w-[334px]" data-node-id="116:1013" data-name="Trend">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgTrend} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[13px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[204px] whitespace-nowrap" data-node-id="116:1017">
          Sun
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[63px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[204px] whitespace-nowrap" data-node-id="116:1018">
          Mon
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[116px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[204px] whitespace-nowrap" data-node-id="116:1019">
          Tue
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[166px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[204px] whitespace-nowrap" data-node-id="116:1020">
          Wed
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[219px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[204px] whitespace-nowrap" data-node-id="116:1021">
          Thu
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[273.5px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-left top-[204px] whitespace-nowrap" data-node-id="116:1022">
          Fri
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[340px] not-italic text-[10px] text-[color:var(--carbon,#151515)] text-right top-[204px] whitespace-nowrap" data-node-id="116:1023">
          Sat
        </p>
      </a>
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1335" data-name="Hit Today" />
      <div className="absolute bg-[#ffffff00] h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1336" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1337" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1338" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1342" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}