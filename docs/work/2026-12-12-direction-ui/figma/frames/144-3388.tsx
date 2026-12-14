const assetPathPrefix = "https://www.figma.com/api/mcp/asset/cb8121e6-624a-4311-8503-febde1e159e3";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/230e30f0398e5e01.svg`;
const imgGroup2 = `${assetPathPrefix}/f68619565b7cad7f.svg`;
const imgGroup3 = `${assetPathPrefix}/d71f2e10a1e4fb31.svg`;
const imgGroup4 = `${assetPathPrefix}/9c17a35de0f8c52b.svg`;
const imgGroup5 = `${assetPathPrefix}/66bc3ed41074ff9b.svg`;

type ProgressProps = {
  className?: string;
  step?: "1";
};

function Progress({ className, step = "1" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:680">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:681" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:682" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:683" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:684" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:685" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:686" data-name="Tick" />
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

export default function Onboarding2SignInError() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:3388" data-name="Onboarding 2 · Sign-in error">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:3389" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:3390">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:3391" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:3392" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="144:3400" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] left-[168.5px] overflow-clip rounded-[18px] size-[56px] top-[104px]" data-node-id="144:3401" data-name="Icon tile">
        <div className="absolute left-[14px] overflow-clip size-[28px] top-[14px]" data-node-id="144:3402" data-name="Icon/shield">
          <div className="absolute inset-[12.5%_20%]" data-node-id="144:3403" data-name="Group">
            <div className="absolute inset-[-5%_-6.25%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[176px] tracking-[-0.56px] w-[329px]" data-node-id="144:3406">
        Your data stays yours
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[220px] w-[313px]" data-node-id="144:3407">
        Three promises before you sign in.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[180px] left-[16px] overflow-clip rounded-[24px] top-[266px] w-[361px]" data-node-id="144:3408" data-name="Promises">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="144:3409" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="144:3410" data-name="Icon/lock">
            <div className="absolute inset-[17.5%_22.5%_15%_22.5%]" data-node-id="144:3411" data-name="Group">
              <div className="absolute inset-[-5.93%_-7.27%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="144:3414">
          Never sold
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="144:3415">
          Not shared for advertising, ever.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[59px] w-[287px]" data-node-id="144:3416" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[74px]" data-node-id="144:3417" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="144:3418" data-name="Icon/sliders">
            <div className="absolute inset-[20%]" data-node-id="144:3419" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="144:3423">
          You decide what syncs
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[92px] whitespace-nowrap" data-node-id="144:3424">
          Nothing leaves your iPhone before you agree.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[119px] w-[287px]" data-node-id="144:3425" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[134px]" data-node-id="144:3426" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="144:3427" data-name="Icon/download">
            <div className="absolute inset-[15%_20%_17.5%_20%]" data-node-id="144:3428" data-name="Group">
              <div className="absolute inset-[-5.93%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[131px] whitespace-nowrap" data-node-id="144:3430">
          Export or delete at any time
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[152px] whitespace-nowrap" data-node-id="144:3431">
          Both are two taps away in Profile.
        </p>
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[630px] w-[361px]" data-node-id="144:3432" data-name="Sign in Apple">
        <div className="absolute bg-[var(--carbon,#151515)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I144:3432;131:626" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--pure,white)] text-center top-[19px] w-[361px]" data-node-id="I144:3432;131:627">
            Sign in with Apple
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[694px] w-[361px]" data-node-id="144:3433" data-name="Sign in Google">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I144:3433;131:623" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[179.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[361px]" data-node-id="I144:3433;131:624">
            Continue with Google
          </p>
        </div>
      </a>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[764px] w-[313px]" data-node-id="144:3434">
        By continuing you agree to the Terms and the Privacy Policy.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[58px] left-[16px] overflow-clip rounded-[20px] top-[556px] w-[361px]" data-node-id="144:3450" data-name="Inline error">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="144:3451" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="144:3452" data-name="Icon/info">
            <div className="absolute inset-[15%]" data-node-id="144:3453" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="144:3456">
          Sign-in didn’t complete
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[31px] whitespace-nowrap" data-node-id="144:3457">
          Nothing was created. Please try again.
        </p>
      </div>
    </div>
  );
}