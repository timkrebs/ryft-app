const assetPathPrefix = "https://www.figma.com/api/mcp/asset/52655397-f6bd-4c9a-ad8d-c5d47ba1048c";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/0b9de3b2d6482dbc.svg`;
const imgLight1 = `${assetPathPrefix}/0f291d7b35dea7d6.svg`;
const imgGroup2 = `${assetPathPrefix}/7cc14a9a69a3a588.svg`;
const imgGroup3 = `${assetPathPrefix}/8d2169e2c4341281.svg`;
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/975be2fa8016c9e4.svg`;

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

export default function RecoveryDetailDe() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="148:2495" data-name="Recovery detail (DE)">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="148:2496" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="148:2497">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="148:2498" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="148:2499" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="148:2506">
        Heute · Sa., 12. Dez.
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="148:2507">
        Erholung
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="148:2508" data-name="Briefing">
        <div className="absolute bg-[#d1fa3880] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="148:2509" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="148:2510" data-name="Icon/sun">
            <div className="absolute inset-[12.5%]" data-node-id="148:2511" data-name="Group">
              <div className="absolute inset-[-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="148:2514">
          Erholung ist hoch
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="148:2515">
          Guter Tag für eine harte Einheit.
        </p>
      </div>
      <div className="absolute bg-[var(--recovery,#24a567)] h-[150px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="148:2516" data-name="Recovery score">
        <div className="absolute left-[210px] size-[220px] top-[60px]" data-node-id="148:2517" data-name="Light">
          <div className="absolute inset-[-27.27%]">
            <img alt="" className="block max-w-none size-full" src={imgLight1} />
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[14px] text-[color:var(--pure,white)] top-[14px] whitespace-nowrap" data-node-id="148:2518">
          Erholung
        </p>
        <div className="absolute bg-[#ffffff42] h-[20px] left-[310px] overflow-clip rounded-[99px] top-[12px] w-[39px]" data-node-id="148:2519" data-name="Chip High">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[19px] not-italic text-[10px] text-[color:var(--pure,white)] text-center top-[4px] whitespace-nowrap" data-node-id="148:2520">
            Hoch
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[52px] text-[color:var(--pure,white)] top-[34px] tracking-[-1.56px] whitespace-nowrap" data-node-id="148:2521">
          82
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[82px] not-italic text-[15px] text-[color:var(--pure,white)] top-[66px] whitespace-nowrap" data-node-id="148:2522">
          %
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[11px] text-[color:var(--pure,white)] top-[120px] whitespace-nowrap" data-node-id="148:2523">
          6 mehr als gestern
        </p>
        <div className="absolute h-[64px] left-[188px] top-[66px] w-[161px]" data-node-id="148:2524" data-name="Bars">
          <div className="absolute bg-[#ffffff8c] h-[27px] left-0 rounded-[3px] top-[37px] w-[6px]" data-node-id="148:2525" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[32px] left-[12px] rounded-[3px] top-[32px] w-[6px]" data-node-id="148:2526" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[29px] left-[24px] rounded-[3px] top-[35px] w-[6px]" data-node-id="148:2527" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[38px] left-[36px] rounded-[3px] top-[26px] w-[6px]" data-node-id="148:2528" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[35px] left-[48px] rounded-[3px] top-[29px] w-[6px]" data-node-id="148:2529" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[45px] left-[60px] rounded-[3px] top-[19px] w-[6px]" data-node-id="148:2530" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[33px] left-[72px] rounded-[3px] top-[31px] w-[6px]" data-node-id="148:2531" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[42px] left-[83px] rounded-[3px] top-[22px] w-[6px]" data-node-id="148:2532" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[47px] left-[95px] rounded-[3px] top-[17px] w-[6px]" data-node-id="148:2533" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[38px] left-[107px] rounded-[3px] top-[26px] w-[6px]" data-node-id="148:2534" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[45px] left-[119px] rounded-[3px] top-[19px] w-[6px]" data-node-id="148:2535" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[51px] left-[131px] rounded-[3px] top-[13px] w-[6px]" data-node-id="148:2536" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[46px] left-[143px] rounded-[3px] top-[18px] w-[6px]" data-node-id="148:2537" data-name="Bar" />
          <div className="absolute bg-[#ffffff8c] h-[58px] left-[155px] rounded-[3px] top-[6px] w-[6px]" data-node-id="148:2538" data-name="Bar" />
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[349px] not-italic text-[10px] text-[color:var(--pure,white)] text-right top-[40px] whitespace-nowrap" data-node-id="148:2539">
          Letzte 14 Tage
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[226px] left-[14px] overflow-clip rounded-[24px] top-[392px] w-[365px]" data-node-id="148:2540" data-name="What moved it">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="148:2541">
          Was sie bewegt hat
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="148:2542">
          ggü. deinem üblichen Bereich
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[52px] whitespace-nowrap" data-node-id="148:2543">
          HRV
        </p>
        <div className="absolute h-[20px] left-[136px] top-[50px] w-[130px]" data-node-id="148:2544" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[130px]" data-node-id="148:2545" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-[59px] rounded-[3px] top-[7px] w-[39px]" data-node-id="148:2546" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[105px] rounded-[2px] top-px w-[4px]" data-node-id="148:2547" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[308px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[52px] whitespace-nowrap" data-node-id="148:2548">
          68 ms
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[18px] top-[80px] w-[329px]" data-node-id="148:2549" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[94px] whitespace-nowrap" data-node-id="148:2550">
          Ruhepuls
        </p>
        <div className="absolute h-[20px] left-[136px] top-[92px] w-[130px]" data-node-id="148:2551" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[130px]" data-node-id="148:2552" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-[46px] rounded-[3px] top-[7px] w-[39px]" data-node-id="148:2553" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[53px] rounded-[2px] top-px w-[4px]" data-node-id="148:2554" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[299px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[94px] whitespace-nowrap" data-node-id="148:2555">
          53 bpm
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[18px] top-[122px] w-[329px]" data-node-id="148:2556" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[136px] whitespace-nowrap" data-node-id="148:2557">
          Schlaf
        </p>
        <div className="absolute h-[20px] left-[136px] top-[134px] w-[130px]" data-node-id="148:2558" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[130px]" data-node-id="148:2559" data-name="Track" />
          <div className="absolute bg-[#7862e952] h-[6px] left-[65px] rounded-[3px] top-[7px] w-[39px]" data-node-id="148:2560" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[115px] rounded-[2px] top-px w-[4px]" data-node-id="148:2561" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[318px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[136px] whitespace-nowrap" data-node-id="148:2562">
          91 %
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[18px] top-[164px] w-[329px]" data-node-id="148:2563" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[178px] whitespace-nowrap" data-node-id="148:2564">
          Last gestern
        </p>
        <div className="absolute h-[20px] left-[136px] top-[176px] w-[130px]" data-node-id="148:2565" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[130px]" data-node-id="148:2566" data-name="Track" />
          <div className="absolute bg-[#ff633452] h-[6px] left-[39px] rounded-[3px] top-[7px] w-[52px]" data-node-id="148:2567" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[79px] rounded-[2px] top-px w-[4px]" data-node-id="148:2568" data-name="Needle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[320px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[178px] whitespace-nowrap" data-node-id="148:2569">
          13.4
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[628px] w-[178px]" data-node-id="148:2570" data-name="Resp. rate">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="148:2571" data-name="Icon/wind">
          <div className="absolute inset-[15%_12.5%_15%_15%]" data-node-id="148:2572" data-name="Group">
            <div className="absolute inset-[-5.71%_-5.52%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="148:2574">
          Atemfrequenz
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="148:2575">
          14.2
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[54px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="148:2576">
          /min
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="148:2577">
          Stabil
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[202px] overflow-clip rounded-[24px] top-[628px] w-[178px]" data-node-id="148:2578" data-name="Skin temp">
        <div className="absolute left-[14px] overflow-clip size-[16px] top-[12px]" data-node-id="148:2579" data-name="Icon/thermo">
          <div className="absolute inset-[15%_34%_10.87%_34%]" data-node-id="148:2580" data-name="Group">
            <div className="absolute inset-[-5.4%_-12.5%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[38px] not-italic text-[13px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="148:2582">
          Hauttemp.
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[14px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[39px] whitespace-nowrap" data-node-id="148:2583">
          −0.2
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="148:2584">
          °C
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[164px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-right top-[46px] whitespace-nowrap" data-node-id="148:2585">
          Im Bereich
        </p>
      </div>
      <div className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" data-node-id="148:2586" data-name="Tab bar">
        <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="I148:2586;131:542" data-name="Tab bar">
          <div className="absolute bg-[#e9e9ed] h-[50px] left-[6px] rounded-[25px] top-[5px] w-[66px]" data-node-id="I148:2586;131:543" data-name="Active" />
          <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="I148:2586;131:544" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[39px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="I148:2586;131:546">
            Heute
          </p>
          <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="I148:2586;131:547" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="I148:2586;131:550">
            Training
          </p>
          <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="I148:2586;131:551" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="I148:2586;131:553">
            Ernährung
          </p>
          <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="I148:2586;131:554" data-name="Icon">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
          </div>
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="I148:2586;131:556">
            Gesundheit
          </p>
        </div>
        <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="I148:2586;131:557" data-name="Quick add">
          <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
            <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
          </div>
        </div>
        <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="I148:2586;131:558" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
        </div>
      </div>
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="148:2587" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="148:2588" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="148:2589" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="148:2590" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="148:2591" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}