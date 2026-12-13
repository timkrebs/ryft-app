const assetPathPrefix = "https://www.figma.com/api/mcp/asset/a165caa5-4e53-4fe9-b9ab-3aeab598aa91";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/53de21d12cb0de87.svg`;
const imgGroup2 = `${assetPathPrefix}/922db932a8ff6ccf.svg`;
const imgGroup3 = `${assetPathPrefix}/27154097a48f88b2.svg`;
const imgGroup4 = `${assetPathPrefix}/c6c4fe9afa92de0d.svg`;
const imgGroup5 = `${assetPathPrefix}/38c1c320cc8ac126.svg`;

type CircleButtonProps = {
  className?: string;
  icon?: "Close";
};

function CircleButton({ className, icon = "Close" }: CircleButtonProps) {
  return (
    <div className={className || "relative size-[40px]"} data-node-id="131:637">
      <div className="absolute left-0 size-[40px] top-0" data-node-id="131:638" data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:639" data-name="Icon/x">
        <div className="absolute inset-1/4" data-node-id="131:640" data-name="Group">
          <div className="absolute inset-[-8%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup} />
          </div>
        </div>
      </div>
    </div>
  );
}

export default function RyftPlusLoading() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:2739" data-name="RYFT Plus · Loading">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:2740" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:2741">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:2742" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:2743" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[28px] left-[149px] overflow-clip rounded-[14px] top-[104px] w-[95px]" data-node-id="144:2750" data-name="Plus chip">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[16px] not-italic text-[13px] text-[color:var(--volt,#d1fa38)] top-[6px] whitespace-nowrap" data-node-id="144:2751">
          RYFT Plus
        </p>
      </div>
      <div className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[0] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[146px] tracking-[-0.56px] w-[329px]" data-node-id="144:2752">
        <p className="leading-[34px] mb-0">Your coach, on top</p>
        <p className="leading-[34px]">of your data</p>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[222px] w-[313px]" data-node-id="144:2753">
        Everything you see today stays free. Plus adds the words and the week ahead.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[240px] left-[16px] overflow-clip rounded-[24px] top-[284px] w-[361px]" data-node-id="144:2754" data-name="What Plus adds">
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[15px]" data-node-id="144:2755" data-name="Icon/sparkle">
          <div className="absolute inset-[15%_12.5%_17.5%_17.5%]" data-node-id="144:2756" data-name="Group">
            <div className="absolute inset-[-5.93%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[7px] whitespace-nowrap" data-node-id="144:2759">
          Coach note
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[26px] whitespace-nowrap" data-node-id="144:2760">
          Two or three sentences on your day. Written by AI.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[47px] w-[297px]" data-node-id="144:2761" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[63px]" data-node-id="144:2762" data-name="Icon/calendar">
          <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="144:2763" data-name="Group">
            <div className="absolute inset-[-5.93%_-6.15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[55px] whitespace-nowrap" data-node-id="144:2766">
          Weekly review
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[74px] whitespace-nowrap" data-node-id="144:2767">
          What changed, and why.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[95px] w-[297px]" data-node-id="144:2768" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[111px]" data-node-id="144:2769" data-name="Icon/chart">
          <div className="absolute inset-[20%]" data-node-id="144:2770" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[103px] whitespace-nowrap" data-node-id="144:2772">
          The week ahead
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[122px] whitespace-nowrap" data-node-id="144:2773">
          Proposals you accept or decline.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[143px] w-[297px]" data-node-id="144:2774" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[159px]" data-node-id="144:2775" data-name="Icon/chat">
          <div className="absolute inset-[20%]" data-node-id="144:2776" data-name="Group">
            <div className="absolute inset-[-6.67%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup4} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[151px] whitespace-nowrap" data-node-id="144:2778">
          Ask
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[170px] whitespace-nowrap" data-node-id="144:2779">
          Questions about your own numbers.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[48px] top-[191px] w-[297px]" data-node-id="144:2780" data-name="Hairline" />
        <div className="absolute left-[18px] overflow-clip size-[18px] top-[207px]" data-node-id="144:2781" data-name="Icon/camera">
          <div className="absolute inset-[20%_15%]" data-node-id="144:2782" data-name="Group">
            <div className="absolute inset-[-6.67%_-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup5} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[199px] whitespace-nowrap" data-node-id="144:2785">
          Meal capture
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[48px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[218px] whitespace-nowrap" data-node-id="144:2786">
          Log a meal from a photo.
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[72px] left-[16px] overflow-clip rounded-[20px] top-[536px] w-[176px]" data-node-id="144:2787" data-name="Plan Yearly">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[12px] left-[15px] rounded-[6px] top-[15px] w-[70px]" data-node-id="144:2811" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[15px] rounded-[5px] top-[41px] w-[100px]" data-node-id="144:2812" data-name="Skeleton" />
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[72px] left-[201px] overflow-clip rounded-[20px] top-[536px] w-[176px]" data-node-id="144:2794" data-name="Plan Monthly">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[12px] left-[15px] rounded-[6px] top-[15px] w-[70px]" data-node-id="144:2813" data-name="Skeleton" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[10px] left-[15px] rounded-[5px] top-[41px] w-[100px]" data-node-id="144:2814" data-name="Skeleton" />
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[626px] w-[313px]" data-node-id="144:2798">
        Renews until cancelled. Terms · Privacy Policy
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] opacity-50 top-[714px] w-[361px]" data-node-id="144:2799" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I144:2799;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I144:2799;131:621">
            Loading prices…
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="144:2800" data-name="Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I144:2800;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I144:2800;131:630">
            Restore purchases
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="144:2801" data-name="Home indicator" />
    </div>
  );
}