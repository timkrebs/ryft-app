const assetPathPrefix = "https://www.figma.com/api/mcp/asset/7eca15ad-4f2e-4a36-8dc9-9cba910265af";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/4daa5043e72690cf.svg`;
const imgGroup2 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgGroup3 = `${assetPathPrefix}/9c249f5d061576bc.svg`;
const imgGroup4 = `${assetPathPrefix}/15fa5c5f84180931.svg`;
const imgGroup5 = `${assetPathPrefix}/53de21d12cb0de87.svg`;
const imgGroup6 = `${assetPathPrefix}/9bc267b00338aa09.svg`;
const imgGroup7 = `${assetPathPrefix}/c6c4fe9afa92de0d.svg`;
const imgGroup8 = `${assetPathPrefix}/81233bf7547f2a6c.svg`;
const imgGroup9 = `${assetPathPrefix}/56e77b0190696f51.svg`;
const imgGroup10 = `${assetPathPrefix}/defee1850a5c6af3.svg`;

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

export default function ProfileMore() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="134:1384" data-name="Profile · More">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="134:1385" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="134:1386">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="134:1387" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="134:1388" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="134:1400">
        Profile
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[104px] whitespace-nowrap" data-node-id="134:1401">
        Data
      </p>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[164px] left-[14px] overflow-clip rounded-[24px] top-[128px] w-[365px]" data-node-id="134:1402" data-name="Data">
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[14px]" data-node-id="134:1403" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1404" data-name="Icon/watch">
            <div className="absolute inset-[12.5%_27.5%]" data-node-id="134:1405" data-name="Group">
              <div className="absolute inset-[-5.33%_-8.89%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="134:1408">
          Devices and sync
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-left top-[32px] whitespace-nowrap" data-node-id="134:1409">
          Last sync 07:12 · 2 sources
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[22px]" data-node-id="134:1410" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1411" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[59px] w-[291px]" data-node-id="134:1413" data-name="Hairline" />
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[70px]" data-node-id="134:1414" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1415" data-name="Icon/heart">
            <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="134:1416" data-name="Group">
              <div className="absolute inset-[-6.71%_-6.15%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[77px] whitespace-nowrap" data-node-id="134:1418">
          Apple Health
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[78px]" data-node-id="134:1419" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1420" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[329px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[78px] whitespace-nowrap" data-node-id="134:1422">
          Connected
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[111px] w-[291px]" data-node-id="134:1423" data-name="Hairline" />
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[122px]" data-node-id="134:1424" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1425" data-name="Icon/shield">
            <div className="absolute inset-[12.5%_20%]" data-node-id="134:1426" data-name="Group">
              <div className="absolute inset-[-5.33%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[129px] whitespace-nowrap" data-node-id="134:1429">
          Privacy and data
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[130px]" data-node-id="134:1430" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1431" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[#ffffff00] h-[60px] left-0 top-0 w-[365px]" data-node-id="140:1544" data-name="Hit Devices and sync" />
        <div className="absolute bg-[#ffffff00] h-[52px] left-0 top-[60px] w-[365px]" data-node-id="140:1547" data-name="Hit Apple Health" />
        <div className="absolute bg-[#ffffff00] h-[52px] left-0 top-[112px] w-[365px]" data-node-id="140:1550" data-name="Hit Privacy and data" />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[310px] whitespace-nowrap" data-node-id="134:1433">
        Resources
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[208px] left-[14px] overflow-clip rounded-[24px] top-[334px] w-[365px]" data-node-id="134:1434" data-name="Resources">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="134:1435" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1436" data-name="Icon/sparkle">
            <div className="absolute inset-[15%_12.5%_17.5%_17.5%]" data-node-id="134:1437" data-name="Group">
              <div className="absolute inset-[-5.93%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="134:1440">{`What's new`}</p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="134:1441" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1442" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[310px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[18px] whitespace-nowrap" data-node-id="134:1444">
          1.0
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="134:1445" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="134:1446" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1447" data-name="Icon/info">
            <div className="absolute inset-[15%]" data-node-id="134:1448" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="134:1451">
          How RYFT scores
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="134:1452" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1453" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="134:1455" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="134:1456" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1457" data-name="Icon/chat">
            <div className="absolute inset-[20%]" data-node-id="134:1458" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="134:1460">
          Help and feedback
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="134:1461" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1462" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[155px] w-[291px]" data-node-id="134:1464" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[166px]" data-node-id="134:1465" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1466" data-name="Icon/star">
            <div className="absolute inset-[15%_15%_19.5%_15%]" data-node-id="134:1467" data-name="Group">
              <div className="absolute inset-[-6.11%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup8} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[173px] whitespace-nowrap" data-node-id="134:1469">
          Rate RYFT
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[174px]" data-node-id="134:1470" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1471" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <a className="absolute bg-[#ffffff00] block cursor-pointer h-[52px] left-0 top-0 w-[365px]" data-node-id="140:1553" data-name="Hit What's new" />
        <a className="absolute bg-[#ffffff00] block cursor-pointer h-[52px] left-0 top-[52px] w-[365px]" data-node-id="140:1556" data-name="Hit How RYFT scores" />
        <a className="absolute bg-[#ffffff00] block cursor-pointer h-[52px] left-0 top-[104px] w-[365px]" data-node-id="140:1559" data-name="Hit Help and feedback" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[560px] whitespace-nowrap" data-node-id="134:1473">
        Legal
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[156px] left-[14px] overflow-clip rounded-[24px] top-[584px] w-[365px]" data-node-id="134:1474" data-name="Legal">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="134:1475" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1476" data-name="Icon/doc">
            <div className="absolute bottom-[12.5%] left-1/4 right-1/4 top-[12.5%]" data-node-id="134:1477" data-name="Group">
              <div className="absolute inset-[-5.33%_-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup9} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="134:1479">
          Privacy policy
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="134:1480" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1481" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="134:1483" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="134:1484" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1485" data-name="Icon/doc">
            <div className="absolute bottom-[12.5%] left-1/4 right-1/4 top-[12.5%]" data-node-id="134:1486" data-name="Group">
              <div className="absolute inset-[-5.33%_-8%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup9} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="134:1488">
          Terms
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="134:1489" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1490" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="134:1492" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="134:1493" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1494" data-name="Icon/book">
            <div className="absolute inset-[15%_20%_12.5%_20%]" data-node-id="134:1495" data-name="Group">
              <div className="absolute inset-[-5.52%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup10} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="134:1497">
          Licences
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="134:1498" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1499" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <a className="absolute bg-[#ffffff00] block cursor-pointer h-[156px] left-0 top-0 w-[365px]" data-node-id="140:1562" data-name="Hit Legal text" />
      </div>
      <a className="absolute block cursor-pointer h-[56px] left-[16px] top-[758px] w-[361px]" data-node-id="134:1501" data-name="Log out">
        <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[56px] left-0 overflow-clip rounded-[28px] top-0 w-[361px]" data-node-id="I134:1501;131:623" data-name="Button">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[179.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[18px] w-[361px]" data-node-id="I134:1501;131:624">
            Log out
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="134:1504" data-name="Home indicator" />
    </div>
  );
}