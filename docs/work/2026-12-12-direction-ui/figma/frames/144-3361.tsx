const assetPathPrefix = "https://www.figma.com/api/mcp/asset/e9ec8306-4401-4490-abae-9526c9abb718";
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup = `${assetPathPrefix}/fddb1c904dc37529.svg`;

export default function ErrorSignedOut() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="144:3361" data-name="Error · Signed out">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="144:3362" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="144:3363">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="144:3364" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="144:3365" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <div className="absolute bg-[var(--pure,white)] left-[168.5px] overflow-clip rounded-[18px] size-[56px] top-[104px]" data-node-id="144:3373" data-name="Icon tile">
        <div className="absolute left-[14px] overflow-clip size-[28px] top-[14px]" data-node-id="144:3374" data-name="Icon/lock">
          <div className="absolute inset-[17.5%_22.5%_15%_22.5%]" data-node-id="144:3375" data-name="Group">
            <div className="absolute inset-[-5.56%_-6.82%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[34px] left-[196.5px] not-italic text-[28px] text-[color:var(--carbon,#151515)] text-center top-[176px] tracking-[-0.56px] w-[329px]" data-node-id="144:3378">
        Please sign in again
      </p>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[22px] left-[196.5px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] text-center top-[220px] w-[313px]" data-node-id="144:3379">
        Your session has ended. Nothing was lost.
      </p>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[630px] w-[361px]" data-node-id="144:3380" data-name="Sign in Apple">
        <div className="absolute bg-[var(--carbon,#151515)] h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I144:3380;131:626" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[180.5px] not-italic text-[16px] text-[color:var(--pure,white)] text-center top-[19px] w-[361px]" data-node-id="I144:3380;131:627">
            Sign in with Apple
          </p>
        </div>
      </a>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[694px] w-[361px]" data-node-id="144:3383" data-name="Sign in Google">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I144:3383;131:623" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[179.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[361px]" data-node-id="I144:3383;131:624">
            Continue with Google
          </p>
        </div>
      </a>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[770px] whitespace-nowrap" data-node-id="144:3386">
        Request ID a81f…c2
      </p>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="144:3387" data-name="Home indicator" />
    </div>
  );
}