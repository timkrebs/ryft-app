const assetPathPrefix = "https://www.figma.com/api/mcp/asset/cc86aa05-24df-4897-9c80-a24171270908";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup = `${assetPathPrefix}/e4e05d2cfa55f3cb.svg`;
const imgIcon5 = `${assetPathPrefix}/e15b4c8113a9c517.svg`;
const imgSleepStages = `${assetPathPrefix}/079a331ed887681d.svg`;
const imgBack = `${assetPathPrefix}/669512a34c693ffc.svg`;
const imgGroup1 = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgDot = `${assetPathPrefix}/561039ef093be507.svg`;
const imgDot1 = `${assetPathPrefix}/3f578e877e787c00.svg`;
const imgDot2 = `${assetPathPrefix}/1a7f5afbc279f0f6.svg`;
const imgDot3 = `${assetPathPrefix}/551a4e2bcf7afed4.svg`;
const imgGroup2 = `${assetPathPrefix}/8ab359fe69afbbe5.svg`;
const imgStateDot = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;
const imgGroup3 = `${assetPathPrefix}/9459c657c587bc4c.svg`;
const imgGroup4 = `${assetPathPrefix}/7cc14a9a69a3a588.svg`;
const imgGroup5 = `${assetPathPrefix}/ffc16317d9b8629a.svg`;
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

export default function SleepDetail() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="125:761" data-name="Sleep detail">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="125:762" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="125:763">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="125:764" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="125:765" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="125:774">
        Last night · Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="125:775">
        Sleep
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="125:794" data-name="Tonight">
        <div className="absolute bg-[#7862e929] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="125:795" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="125:960" data-name="Icon moon">
            <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="125:961" data-name="Group">
              <div className="absolute inset-[-6.2%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="125:798">
          Bed by 22:50
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="125:799">
          Recommended for a 07:10 wake-up.
        </p>
        <div className="absolute left-[335px] size-[20px] top-[19px]" data-node-id="125:800" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[206px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="125:898" data-name="Sleep score">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="125:899">
          Sleep score
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[272px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[16px] whitespace-nowrap" data-node-id="125:900">
          23:38 – 07:10
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[#151515] text-[44px] top-[37px] tracking-[-1.32px] whitespace-nowrap" data-node-id="125:901">
          91
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[70px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="125:902">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[95px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[66px] whitespace-nowrap" data-node-id="125:903">
          7h 32m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[97px] whitespace-nowrap" data-node-id="125:904">
          Awake
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[118px] whitespace-nowrap" data-node-id="125:905">
          REM
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[139px] whitespace-nowrap" data-node-id="125:906">
          Light
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[9px] text-[color:var(--muted,#6c6c73)] top-[160px] whitespace-nowrap" data-node-id="125:907">
          Deep
        </p>
        <div className="absolute h-[90px] left-[62px] top-[94px] w-[284px]" data-node-id="125:908" data-name="Sleep stages">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgSleepStages} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[62px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[186px] whitespace-nowrap" data-node-id="125:941">
          23:38
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[190px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[186px] whitespace-nowrap" data-node-id="125:942">
          03:00
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[321px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[186px] whitespace-nowrap" data-node-id="125:943">
          07:10
        </p>
      </div>
      <a className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" data-node-id="125:956" data-name="Back">
        <div className="absolute inset-[-30%_-45%_-60%_-45%]">
          <img alt="" className="block max-w-none size-full" src={imgBack} />
        </div>
      </a>
      <div className="absolute left-[25px] overflow-clip size-[20px] top-[64px]" data-node-id="125:957" data-name="Icon left">
        <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="125:958" data-name="Group">
          <div className="absolute inset-[-6.67%_-13.33%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup1} />
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[448px] w-[365px]" data-node-id="125:963" data-name="Stages">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="125:964">
          Stages
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="125:965">
          7h 32m total
        </p>
        <div className="absolute left-[18px] size-[8px] top-[50px]" data-node-id="125:966" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="125:967">
          Awake
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[92px] overflow-clip rounded-[3px] top-[51px] w-[150px]" data-node-id="125:968" data-name="Track">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[6px] left-0 rounded-[3px] top-0 w-[9px]" data-node-id="125:969" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[281px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="125:970">
          14m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[329px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="125:971">
          3%
        </p>
        <div className="absolute left-[18px] size-[8px] top-[75px]" data-node-id="125:972" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot1} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="125:973">
          REM
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[92px] overflow-clip rounded-[3px] top-[76px] w-[150px]" data-node-id="125:974" data-name="Track">
          <div className="absolute bg-[var(--sleep,#7862e9)] h-[6px] left-0 rounded-[3px] top-0 w-[69px]" data-node-id="125:975" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[263px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="125:976">
          1h 44m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[322px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[71px] whitespace-nowrap" data-node-id="125:977">
          23%
        </p>
        <div className="absolute left-[18px] size-[8px] top-[100px]" data-node-id="125:978" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot2} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[96px] whitespace-nowrap" data-node-id="125:979">
          Light
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[92px] overflow-clip rounded-[3px] top-[101px] w-[150px]" data-node-id="125:980" data-name="Track">
          <div className="absolute bg-[#c9c9cf] h-[6px] left-0 rounded-[3px] top-0 w-[150px]" data-node-id="125:981" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[261px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[96px] whitespace-nowrap" data-node-id="125:982">
          3h 46m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[322px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[96px] whitespace-nowrap" data-node-id="125:983">
          50%
        </p>
        <div className="absolute left-[18px] size-[8px] top-[125px]" data-node-id="125:984" data-name="Dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgDot3} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[34px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="125:985">
          Deep
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-[92px] overflow-clip rounded-[3px] top-[126px] w-[150px]" data-node-id="125:986" data-name="Track">
          <div className="absolute bg-[var(--carbon,#151515)] h-[6px] left-0 rounded-[3px] top-0 w-[72px]" data-node-id="125:987" data-name="Value" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[263px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="125:988">
          1h 48m
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[322px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[121px] whitespace-nowrap" data-node-id="125:989">
          24%
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[608px] w-[178px]" data-node-id="125:990" data-name="Efficiency">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="125:991" data-name="Icon gauge">
          <div className="absolute inset-[16.97%_15%_30%_15%]" data-node-id="125:992" data-name="Group">
            <div className="absolute inset-[-7.54%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="125:995">
          Efficiency
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="125:996">
          97
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[39px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="125:997">
          %
        </p>
        <div className="absolute left-[97px] size-[6px] top-[50px]" data-node-id="137:1018" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[107px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="125:998">
          +2% vs. 7d
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[608px] w-[178px]" data-node-id="125:999" data-name="HRV">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="125:1000" data-name="Icon pulse">
          <div className="absolute inset-[30%_10%]" data-node-id="125:1001" data-name="Group">
            <div className="absolute inset-[-10%_-5%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="125:1003">
          HRV
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="125:1004">
          68
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[41px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="125:1005">
          ms
        </p>
        <div className="absolute left-[96px] size-[6px] top-[50px]" data-node-id="137:1019" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[106px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="125:1006">
          +9% vs. 7d
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[692px] w-[178px]" data-node-id="125:1007" data-name="Resp. rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="125:1008" data-name="Icon wind">
          <div className="absolute inset-[15%_12.5%_15%_15%]" data-node-id="125:1009" data-name="Group">
            <div className="absolute inset-[-5.71%_-5.52%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="125:1011">
          Resp. rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="125:1012">
          14.2
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[54px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="125:1013">
          /min
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="125:1014">
          Stable
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[692px] w-[178px]" data-node-id="125:1015" data-name="Sleep debt">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="125:1016" data-name="Icon clock">
          <div className="absolute inset-[15%]" data-node-id="125:1017" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup5} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="125:1020">
          Sleep debt
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="125:1021">
          0h 20m
        </p>
        <div className="absolute left-[90px] size-[6px] top-[50px]" data-node-id="137:1020" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[100px] not-italic text-[11px] text-[color:var(--carbon,#151515)] top-[46px] whitespace-nowrap" data-node-id="125:1022">
          −25m vs. 7d
        </p>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1362" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1363" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1364" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1365" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1370" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}