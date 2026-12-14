const assetPathPrefix = "https://www.figma.com/api/mcp/asset/6c23f42c-408a-4c0f-8e9c-483c0f5165cf";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/c6c4fe9afa92de0d.svg`;
const imgGroup2 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgGroup3 = `${assetPathPrefix}/53de21d12cb0de87.svg`;
const imgGroup4 = `${assetPathPrefix}/45d4caa184ff2afe.svg`;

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

export default function ProfileHelpAndFeedback() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="138:1769" data-name="Profile · Help and feedback">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="138:1770" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="138:1771">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="138:1772" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="138:1773" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="138:1785">
        Help and feedback
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="138:1786" data-name="Home indicator" />
      <div className="absolute bg-[var(--pure,white)] h-[156px] left-[14px] overflow-clip rounded-[24px] top-[104px] w-[365px]" data-node-id="138:1787" data-name="Group">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="138:1788" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="138:1789" data-name="Icon/chat">
            <div className="absolute inset-[20%]" data-node-id="138:1790" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="138:1792">
          Report a problem
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="138:1793" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1794" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="138:1796" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="138:1797" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="138:1798" data-name="Icon/sparkle">
            <div className="absolute inset-[15%_12.5%_17.5%_17.5%]" data-node-id="138:1799" data-name="Group">
              <div className="absolute inset-[-5.93%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="138:1802">
          Request a feature
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="138:1803" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1804" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="138:1806" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="138:1807" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="138:1808" data-name="Icon/note">
            <div className="absolute inset-[15.06%_15.06%_20%_20%]" data-node-id="138:1809" data-name="Group">
              <div className="absolute inset-[-6.16%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="138:1812">
          Contact support
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="138:1813" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1814" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[200px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[122px] whitespace-nowrap" data-node-id="138:1816">
          support@ryftlab.de
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[280px] whitespace-nowrap" data-node-id="138:1817">
        Diagnostics
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[304px] w-[365px]" data-node-id="138:1818" data-name="Diagnostics">
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="138:1819">
          Request ID
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[293px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="138:1820">
          a81f…c2
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[16px] top-[51px] w-[333px]" data-node-id="138:1821" data-name="Hairline" />
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[16px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="138:1822">
          Share sync log
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="138:1823" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="138:1824" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[416px] w-[349px]" data-node-id="138:1826">
        Include the request ID when you write to us.
      </p>
    </div>
  );
}