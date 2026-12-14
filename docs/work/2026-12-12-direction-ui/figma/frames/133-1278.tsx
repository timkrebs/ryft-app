const assetPathPrefix = "https://www.figma.com/api/mcp/asset/745a5b2b-f5b5-4b01-bedb-3a0b4f84eecb";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgGroup1 = `${assetPathPrefix}/fab5741d205fc0af.svg`;
const imgGroup2 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgGroup3 = `${assetPathPrefix}/98b0543c6c127b15.svg`;
const imgGroup4 = `${assetPathPrefix}/b22eb2543f0dfbe5.svg`;
const imgGroup5 = `${assetPathPrefix}/c1423c74a2b33d1e.svg`;
const imgGroup6 = `${assetPathPrefix}/cd5d5b4189a76945.svg`;
const imgGroup7 = `${assetPathPrefix}/bb53860c6fd5f83e.svg`;
const imgGroup8 = `${assetPathPrefix}/35baf3eca23b3a36.svg`;
const imgGroup9 = `${assetPathPrefix}/19b10b053afb5800.svg`;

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

export default function SelectActivity() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="133:1278" data-name="Select activity">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="133:1279" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="133:1280">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="133:1281" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="133:1282" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[196.5px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="133:1294">
        Select activity
      </p>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[16px] overflow-clip rounded-[18px] top-[104px] w-[83px]" data-node-id="133:1295" data-name="Chip Running">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[40.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="133:1296">
          Running
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[107px] overflow-clip rounded-[18px] top-[104px] w-[81px]" data-node-id="133:1297" data-name="Chip Walking">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="133:1298">
          Walking
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[196px] overflow-clip rounded-[18px] top-[104px] w-[78px]" data-node-id="133:1299" data-name="Chip Cycling">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[38px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="133:1300">
          Cycling
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[282px] overflow-clip rounded-[18px] top-[104px] w-[87px]" data-node-id="133:1301" data-name="Chip Strength">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[42.5px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="133:1302">
          Strength
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] border border-[var(--hairline,#e4e4e8)] border-solid h-[36px] left-[377px] overflow-clip rounded-[18px] top-[104px] w-[98px]" data-node-id="133:1303" data-name="Chip Swimming">
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[48px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-center top-[9px] whitespace-nowrap" data-node-id="133:1304">
          Swimming
        </p>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[158px] whitespace-nowrap" data-node-id="133:1305">
        Most frequent
      </p>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[156px] left-[14px] overflow-clip rounded-[24px] top-[182px] w-[365px]" data-node-id="133:1306" data-name="Most frequent">
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="133:1307" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1308" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="133:1309" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup1} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[17px] whitespace-nowrap" data-node-id="133:1311">
          Strength training
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="133:1312" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1313" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="133:1315" data-name="Hairline" />
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="133:1316" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1317" data-name="Icon/run">
            <div className="absolute inset-[12.5%_17.5%_10%_22.5%]" data-node-id="133:1318" data-name="Group">
              <div className="absolute inset-[-5.16%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[69px] whitespace-nowrap" data-node-id="133:1321">
          Outdoor run
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="133:1322" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1323" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="133:1325" data-name="Hairline" />
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="133:1326" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1327" data-name="Icon/walk">
            <div className="absolute bottom-[10%] left-[32.5%] right-1/4 top-[12.5%]" data-node-id="133:1328" data-name="Group">
              <div className="absolute inset-[-5.16%_-9.41%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[121px] whitespace-nowrap" data-node-id="133:1331">
          Outdoor walk
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="133:1332" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1333" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[358px] whitespace-nowrap" data-node-id="133:1335">
        Running
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[156px] left-[14px] overflow-clip rounded-[24px] top-[382px] w-[365px]" data-node-id="133:1336" data-name="Running">
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="133:1337" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1338" data-name="Icon/run">
            <div className="absolute inset-[12.5%_17.5%_10%_22.5%]" data-node-id="133:1339" data-name="Group">
              <div className="absolute inset-[-5.16%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="133:1342">
          Indoor run
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="133:1343" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1344" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="133:1346" data-name="Hairline" />
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="133:1347" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1348" data-name="Icon/mountain">
            <div className="absolute inset-[35%_12.5%_20%_12.5%]" data-node-id="133:1349" data-name="Group">
              <div className="absolute inset-[-8.89%_-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="133:1351">
          Trail run
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="133:1352" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1353" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="133:1355" data-name="Hairline" />
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="133:1356" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1357" data-name="Icon/target">
            <div className="absolute inset-[15%]" data-node-id="133:1358" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[121px] whitespace-nowrap" data-node-id="133:1361">
          Track run
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="133:1362" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1363" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[558px] whitespace-nowrap" data-node-id="133:1365">
        Cycling
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[582px] w-[365px]" data-node-id="133:1366" data-name="Cycling">
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="133:1367" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1368" data-name="Icon/bike">
            <div className="absolute bottom-[17.5%] left-[10%] right-[10%] top-1/4" data-node-id="133:1369" data-name="Group">
              <div className="absolute inset-[-6.96%_-5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="133:1373">
          Outdoor ride
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="133:1374" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1375" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="133:1377" data-name="Hairline" />
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="133:1378" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1379" data-name="Icon/bike">
            <div className="absolute bottom-[17.5%] left-[10%] right-[10%] top-1/4" data-node-id="133:1380" data-name="Group">
              <div className="absolute inset-[-6.96%_-5%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="133:1384">
          Indoor ride
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="133:1385" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1386" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[706px] whitespace-nowrap" data-node-id="133:1388">
        Walking
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[730px] w-[365px]" data-node-id="133:1389" data-name="Walking">
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="133:1390" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1391" data-name="Icon/walk">
            <div className="absolute bottom-[10%] left-[32.5%] right-1/4 top-[12.5%]" data-node-id="133:1392" data-name="Group">
              <div className="absolute inset-[-5.16%_-9.41%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="133:1395">
          Indoor walk
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="133:1396" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1397" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="133:1399" data-name="Hairline" />
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="133:1400" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="133:1401" data-name="Icon/mountain">
            <div className="absolute inset-[35%_12.5%_20%_12.5%]" data-node-id="133:1402" data-name="Group">
              <div className="absolute inset-[-8.89%_-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup8} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="133:1404">
          Hike
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="133:1405" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="133:1406" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
      </div>
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[52px] left-[16px] overflow-clip rounded-[26px] shadow-[0px_8px_24px_0px_#14141f1f] top-[772px] w-[361px]" data-node-id="133:1408" data-name="Search">
        <div className="absolute left-[17px] overflow-clip size-[20px] top-[15px]" data-node-id="133:1409" data-name="Icon/search">
          <div className="absolute inset-[20%_17.5%_17.5%_20%]" data-node-id="133:1410" data-name="Group">
            <div className="absolute inset-[-6.4%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup9} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[47px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[16px] whitespace-nowrap" data-node-id="133:1413">
          Search activities
        </p>
      </div>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="133:1414" data-name="Home indicator" />
    </div>
  );
}