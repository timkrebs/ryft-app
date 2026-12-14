const assetPathPrefix = "https://www.figma.com/api/mcp/asset/c8cdef90-f6eb-4faf-8577-445e5c94fde6";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/0b9de3b2d6482dbc.svg`;
const imgLight1 = `${assetPathPrefix}/0f291d7b35dea7d6.svg`;
const imgGroup2 = `${assetPathPrefix}/7cc14a9a69a3a588.svg`;
const imgGroup3 = `${assetPathPrefix}/8d2169e2c4341281.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Today";
};

function TabBar({ className, active = "Today" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:541">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:542" data-name="Tab bar">
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[6px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:543" data-name="Active" />
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:544" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:546">
          Today
        </p>
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:547" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:550">
          Train
        </p>
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:551" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:553">
          Fuel
        </p>
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:554" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:556">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:557" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:558" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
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

export default function RecoveryDetail() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="133:841" data-name="Recovery detail">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="133:842" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="133:843">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="133:844" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="133:845" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="133:857">
        Today · Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="133:858">
        Recovery
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="133:859" data-name="Briefing">
        <div className="absolute bg-[#d1fa3880] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="133:860" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="133:861" data-name="Icon/sun">
            <div className="absolute inset-[12.5%]" data-node-id="133:862" data-name="Group">
              <div className="absolute inset-[-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:865">
          Recovery is high
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="133:866">
          A good day for a hard session.
        </p>
      </div>
      <div className="absolute bg-[var(--recovery,#24a567)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="133:867" data-name="Recovery score">
        <div className="absolute left-[210px] size-[220px] top-[60px]" data-node-id="133:868" data-name="Light">
          <div className="absolute inset-[-27.27%]">
            <img alt="" className="block max-w-none size-full" src={imgLight1} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--pure,white)] top-[14px] whitespace-nowrap" data-node-id="133:869">
          Recovery
        </p>
        <div className="absolute bg-[#ffffff42] h-[20px] left-[310px] overflow-clip rounded-[99px] top-[12px] w-[39px]" data-node-id="133:870" data-name="Chip High">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[19.5px] not-italic text-[10px] text-[color:var(--pure,white)] text-center top-[4px] whitespace-nowrap" data-node-id="133:871">
            High
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[52px] text-[color:var(--pure,white)] top-[34px] tracking-[-1.56px] whitespace-nowrap" data-node-id="133:872">
          82
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[82px] not-italic text-[15px] text-[color:var(--pure,white)] top-[66px] whitespace-nowrap" data-node-id="133:873">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[11px] text-[color:var(--pure,white)] top-[120px] whitespace-nowrap" data-node-id="133:874">
          Up 6 from yesterday
        </p>
        <div className="absolute h-[64px] left-[188px] top-[66px] w-[161px]" data-node-id="133:875" data-name="Bars">
          <div className="absolute bg-[#ffffff8c] h-[27px] left-0 rounded-[3px] top-[37px] w-[6px]" data-node-id="133:876" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[32px] left-[12px] rounded-[3px] top-[32px] w-[6px]" data-node-id="133:877" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[29px] left-[24px] rounded-[3px] top-[35px] w-[6px]" data-node-id="133:878" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[38px] left-[36px] rounded-[3px] top-[26px] w-[6px]" data-node-id="133:879" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[35px] left-[48px] rounded-[3px] top-[29px] w-[6px]" data-node-id="133:880" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[45px] left-[60px] rounded-[3px] top-[19px] w-[6px]" data-node-id="133:881" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[33px] left-[72px] rounded-[3px] top-[31px] w-[6px]" data-node-id="133:882" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[42px] left-[83px] rounded-[3px] top-[22px] w-[6px]" data-node-id="133:883" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[47px] left-[95px] rounded-[3px] top-[17px] w-[6px]" data-node-id="133:884" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[38px] left-[107px] rounded-[3px] top-[26px] w-[6px]" data-node-id="133:885" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[45px] left-[119px] rounded-[3px] top-[19px] w-[6px]" data-node-id="133:886" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[51px] left-[131px] rounded-[3px] top-[13px] w-[6px]" data-node-id="133:887" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[46px] left-[143px] rounded-[3px] top-[18px] w-[6px]" data-node-id="133:888" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[58px] left-[155px] rounded-[3px] top-[6px] w-[6px]" data-node-id="133:889" data-name="Bar" />
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[10px] text-[color:var(--pure,white)] text-right top-[40px] whitespace-nowrap" data-node-id="133:890">
          Last 14 days
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[226px] left-[14px] overflow-clip rounded-[24px] top-[392px] w-[365px]" data-node-id="133:891" data-name="What moved it">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="133:892">
          What moved it
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="133:893">
          against your usual range
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[52px] whitespace-nowrap" data-node-id="133:894">
          HRV
        </p>
        <div className="absolute h-[20px] left-[136px] top-[50px] w-[130px]" data-node-id="133:895" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[130px]" data-node-id="133:896" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-[59px] rounded-[3px] top-[7px] w-[39px]" data-node-id="133:897" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[105px] rounded-[2px] top-px w-[4px]" data-node-id="133:898" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[308px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[52px] whitespace-nowrap" data-node-id="133:899">
          68 ms
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[18px] top-[80px] w-[329px]" data-node-id="133:900" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[94px] whitespace-nowrap" data-node-id="133:901">
          Resting HR
        </p>
        <div className="absolute h-[20px] left-[136px] top-[92px] w-[130px]" data-node-id="133:902" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[130px]" data-node-id="133:903" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-[46px] rounded-[3px] top-[7px] w-[39px]" data-node-id="133:904" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[53px] rounded-[2px] top-px w-[4px]" data-node-id="133:905" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[299px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[94px] whitespace-nowrap" data-node-id="133:906">
          53 bpm
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[18px] top-[122px] w-[329px]" data-node-id="133:907" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[136px] whitespace-nowrap" data-node-id="133:908">
          Sleep
        </p>
        <div className="absolute h-[20px] left-[136px] top-[134px] w-[130px]" data-node-id="133:909" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[130px]" data-node-id="133:910" data-name="Track" />
          <div className="absolute bg-[#7862e952] h-[6px] left-[65px] rounded-[3px] top-[7px] w-[39px]" data-node-id="133:911" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[115px] rounded-[2px] top-px w-[4px]" data-node-id="133:912" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[318px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[136px] whitespace-nowrap" data-node-id="133:913">
          91 %
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[18px] top-[164px] w-[329px]" data-node-id="133:914" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[178px] whitespace-nowrap" data-node-id="133:915">
          Strain yesterday
        </p>
        <div className="absolute h-[20px] left-[136px] top-[176px] w-[130px]" data-node-id="133:916" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[130px]" data-node-id="133:917" data-name="Track" />
          <div className="absolute bg-[#ff633452] h-[6px] left-[39px] rounded-[3px] top-[7px] w-[52px]" data-node-id="133:918" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[79px] rounded-[2px] top-px w-[4px]" data-node-id="133:919" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[320px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[178px] whitespace-nowrap" data-node-id="133:920">
          13.4
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[628px] w-[178px]" data-node-id="133:921" data-name="Resp. rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="133:922" data-name="Icon/wind">
          <div className="absolute inset-[15%_12.5%_15%_15%]" data-node-id="133:923" data-name="Group">
            <div className="absolute inset-[-5.71%_-5.52%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:925">
          Resp. rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="133:926">
          14.2
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[54px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="133:927">
          /min
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="133:928">
          Stable
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[628px] w-[178px]" data-node-id="133:929" data-name="Skin temp">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="133:930" data-name="Icon/thermo">
          <div className="absolute inset-[15%_34%_10.87%_34%]" data-node-id="133:931" data-name="Group">
            <div className="absolute inset-[-5.4%_-12.5%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="133:933">
          Skin temp
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="133:934">
          −0.2
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="133:935">
          °C
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="133:936">
          In range
        </p>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1372" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1373" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1374" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1375" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1380" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}