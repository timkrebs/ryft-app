const assetPathPrefix = "https://www.figma.com/api/mcp/asset/e18f8b73-19e4-4543-bd2d-0c18993c9c63";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/43cf0ada7c54f2cb.svg`;
const imgLink = `${assetPathPrefix}/7a2194401e42e14d.svg`;
const imgGroup2 = `${assetPathPrefix}/7d95ea8dacc784a7.svg`;
const imgGroup3 = `${assetPathPrefix}/f68619565b7cad7f.svg`;
const imgGroup4 = `${assetPathPrefix}/352baf132fb2728a.svg`;
const imgGroup5 = `${assetPathPrefix}/ac8497a6a1ea6ece.svg`;
const imgGroup6 = `${assetPathPrefix}/e00607d2ab821aad.svg`;

type ProgressProps = {
  className?: string;
  step?: "4";
};

function Progress({ className, step = "4" }: ProgressProps) {
  return (
    <div className={className || "h-[4px] relative w-[164px]"} data-node-id="131:701">
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-0 rounded-[2px] top-0 w-[24px]" data-node-id="131:702" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[28px] rounded-[2px] top-0 w-[24px]" data-node-id="131:703" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[56px] rounded-[2px] top-0 w-[24px]" data-node-id="131:704" data-name="Tick" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[4px] left-[84px] rounded-[2px] top-0 w-[24px]" data-node-id="131:705" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[112px] rounded-[2px] top-0 w-[24px]" data-node-id="131:706" data-name="Tick" />
      <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[4px] left-[140px] rounded-[2px] top-0 w-[24px]" data-node-id="131:707" data-name="Tick" />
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

export default function Onboarding7ADirectConnection() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="132:962" data-name="Onboarding 7a · Direct connection">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="132:963" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="132:964">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="132:965" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="132:966" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <Progress className="absolute h-[4px] left-[114.5px] top-[72px] w-[164px]" />
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="132:985" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] left-[122.5px] overflow-clip rounded-[19px] size-[60px] top-[104px]" data-node-id="132:986" data-name="Device">
        <div className="absolute left-[15px] overflow-clip size-[30px] top-[15px]" data-node-id="132:987" data-name="Icon/watch">
          <div className="absolute inset-[12.5%_27.5%]" data-node-id="132:988" data-name="Group">
            <div className="absolute inset-[-4.67%_-7.78%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] left-[210.5px] overflow-clip rounded-[19px] size-[60px] top-[104px]" data-node-id="132:991" data-name="RYFT">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[24px] text-[color:var(--volt,#d1fa38)] top-[15px] tracking-[-0.36px] whitespace-nowrap" data-node-id="132:992">
          R
        </p>
      </div>
      <div className="absolute left-[180.5px] size-[32px] top-[118px]" data-node-id="132:993" data-name="Link">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgLink} />
      </div>
      <div className="absolute left-[188.5px] overflow-clip size-[16px] top-[126px]" data-node-id="132:994" data-name="Icon/link">
        <div className="absolute inset-[18.95%]" data-node-id="132:995" data-name="Group">
          <div className="absolute inset-[-6.44%]">
            <img alt="" className="block max-w-none size-full" src={imgGroup2} />
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[180px] tracking-[-0.56px] w-[329px]" data-node-id="132:997">
        Connect Garmin directly
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[224px] w-[313px]" data-node-id="132:998">
        Sleep and overnight HRV arrive straight from Garmin Connect, from today on.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[240px] left-[16px] overflow-clip rounded-[24px] top-[292px] w-[361px]" data-node-id="132:999" data-name="Promises">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="132:1000" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="132:1001" data-name="Icon/lock">
            <div className="absolute inset-[17.5%_22.5%_15%_22.5%]" data-node-id="132:1002" data-name="Group">
              <div className="absolute inset-[-5.93%_-7.27%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[11px] whitespace-nowrap" data-node-id="132:1005">
          Read only
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[32px] whitespace-nowrap" data-node-id="132:1006">
          RYFT never writes to your Garmin account.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[59px] w-[287px]" data-node-id="132:1007" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[74px]" data-node-id="132:1008" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="132:1009" data-name="Icon/target">
            <div className="absolute inset-[15%]" data-node-id="132:1010" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[71px] whitespace-nowrap" data-node-id="132:1013">
          Only what your scores need
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[92px] whitespace-nowrap" data-node-id="132:1014">
          Sleep, heart rate, HRV and workouts.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[119px] w-[287px]" data-node-id="132:1015" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[134px]" data-node-id="132:1016" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="132:1017" data-name="Icon/x">
            <div className="absolute inset-1/4" data-node-id="132:1018" data-name="Group">
              <div className="absolute inset-[-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[131px] whitespace-nowrap" data-node-id="132:1020">
          Disconnect at any time
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[152px] whitespace-nowrap" data-node-id="132:1021">
          RYFT then deletes what Garmin sent.
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[179px] w-[287px]" data-node-id="208:2074" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[194px]" data-node-id="208:2075" data-name="Icon tile">
          <div className="absolute left-[6px] overflow-clip size-[20px] top-[6px]" data-node-id="208:2081" data-name="Icon/calendar">
            <div className="absolute inset-[15%_17.5%_17.5%_17.5%]" data-node-id="208:2082" data-name="Group">
              <div className="absolute inset-[-5.93%_-6.15%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[191px] whitespace-nowrap" data-node-id="208:2079">
          From today on
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[212px] whitespace-nowrap" data-node-id="208:2080">
          Your history still comes from Apple Health.
        </p>
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[714px] w-[361px]" data-node-id="132:1022" data-name="CTA">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I132:1022;131:620" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[19px] w-[361px]" data-node-id="I132:1022;131:621">
            Continue to Garmin Connect
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[44px] left-[16px] top-[774px] w-[361px]" data-node-id="132:1025" data-name="Quiet">
        <div className="absolute h-[44px] left-0 overflow-clip rounded-[22px] top-0 w-[361px]" data-node-id="I132:1025;131:629" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[180.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[13px] w-[361px]" data-node-id="I132:1025;131:630">
            Use Apple Health instead
          </p>
        </div>
      </a>
    </div>
  );
}
