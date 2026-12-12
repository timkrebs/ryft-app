const assetPathPrefix = "https://www.figma.com/api/mcp/asset/4e28c3b5-46a2-4aae-9987-4d15781d196c";
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/0b62ae11e332afcc.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6b920bf0ab6db0e1.svg`;
const imgSync = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;
const imgGroup1 = `${assetPathPrefix}/de0affc707cb07dd.svg`;
const imgGroup2 = `${assetPathPrefix}/b2a36d078f8889e9.svg`;
const imgGroup3 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgGroup4 = `${assetPathPrefix}/352baf132fb2728a.svg`;
const imgGroup5 = `${assetPathPrefix}/f68619565b7cad7f.svg`;
const imgGroup6 = `${assetPathPrefix}/a75d2b01b55408df.svg`;
const imgGroup7 = `${assetPathPrefix}/d71f2e10a1e4fb31.svg`;
const imgGroup8 = `${assetPathPrefix}/76192abce4cbd045.svg`;
const imgGroup9 = `${assetPathPrefix}/45d4caa184ff2afe.svg`;
const imgGroup10 = `${assetPathPrefix}/56195d22401fbaad.svg`;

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

export default function Profile() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="134:1268" data-name="Profile">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="134:1269" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="134:1270">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="134:1271" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="134:1272" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[197px] not-italic text-[16px] text-[color:var(--carbon,#151515)] text-center top-[64px] whitespace-nowrap" data-node-id="134:1284">
        Profile
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[84px] left-[14px] overflow-clip rounded-[24px] top-[104px] w-[365px]" data-node-id="134:1285" data-name="Identity">
        <div className="absolute left-[16px] size-[52px] top-[16px]" data-node-id="134:1286" data-name="Avatar">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[31px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[32px] whitespace-nowrap" data-node-id="134:1287">
          TK
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[82px] not-italic text-[18px] text-[color:var(--carbon,#151515)] top-[19px] whitespace-nowrap" data-node-id="134:1288">
          Tim K.
        </p>
        <div className="absolute left-[82px] size-[6px] top-[51px]" data-node-id="134:1289" data-name="Sync">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgSync} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[94px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="134:1290">
          Synced 07:12 · Apple Health, Garmin
        </p>
      </div>
      <a className="absolute bg-[var(--carbon,#151515)] block cursor-pointer h-[76px] left-[14px] overflow-clip rounded-[24px] top-[198px] w-[365px]" data-node-id="134:1291" data-name="RYFT Plus">
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[22px] left-[16px] overflow-clip rounded-[11px] top-[15px] w-[44px]" data-node-id="134:1292" data-name="Chip">
          <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[11px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-left top-[4px] whitespace-nowrap" data-node-id="134:1293">
            Plus
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[70px] not-italic text-[15px] text-[color:var(--pure,white)] text-left top-[17px] whitespace-nowrap" data-node-id="134:1294">
          RYFT Plus
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[16px] not-italic text-[#ffffffb3] text-[12px] text-left top-[46px] whitespace-nowrap" data-node-id="134:1295">
          Coach note, weekly review and Ask.
        </p>
        <div className="absolute left-[333px] overflow-clip size-[20px] top-[28px]" data-node-id="134:1296" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1297" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[292px] whitespace-nowrap" data-node-id="134:1299">
        You
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[104px] left-[14px] overflow-clip rounded-[24px] top-[316px] w-[365px]" data-node-id="134:1300" data-name="You">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="134:1301" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1302" data-name="Icon/user">
            <div className="absolute inset-[19%_17.5%_15%_17.5%]" data-node-id="134:1303" data-name="Group">
              <div className="absolute inset-[-6.06%_-6.16%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="134:1306">
          Body and baselines
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="134:1307" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1308" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="134:1310" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="134:1311" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1312" data-name="Icon/target">
            <div className="absolute inset-[15%]" data-node-id="134:1313" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[69px] whitespace-nowrap" data-node-id="134:1316">
          Goal
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="134:1317" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1318" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[291px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] top-[70px] whitespace-nowrap" data-node-id="134:1320">
          Event
        </p>
        <a className="absolute bg-[#ffffff00] block cursor-pointer h-[52px] left-0 top-0 w-[365px]" data-node-id="140:1520" data-name="Hit Body and baselines" />
        <a className="absolute bg-[#ffffff00] block cursor-pointer h-[52px] left-0 top-[52px] w-[365px]" data-node-id="140:1523" data-name="Hit Goal" />
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[438px] whitespace-nowrap" data-node-id="134:1321">
        General
      </p>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[312px] left-[14px] overflow-clip rounded-[24px] top-[462px] w-[365px]" data-node-id="134:1322" data-name="General">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="134:1323" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1324" data-name="Icon/lock">
            <div className="absolute inset-[17.5%_22.5%_15%_22.5%]" data-node-id="134:1325" data-name="Group">
              <div className="absolute inset-[-5.93%_-7.27%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[17px] whitespace-nowrap" data-node-id="134:1328">
          Account
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="134:1329" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1330" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[51px] w-[291px]" data-node-id="134:1332" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[62px]" data-node-id="134:1333" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1334" data-name="Icon/bell">
            <div className="absolute inset-[20%_17.5%_12.5%_17.5%]" data-node-id="134:1335" data-name="Group">
              <div className="absolute inset-[-5.93%_-6.15%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[69px] whitespace-nowrap" data-node-id="134:1337">
          Notifications
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[70px]" data-node-id="134:1338" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1339" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[329px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[70px] whitespace-nowrap" data-node-id="134:1341">
          On
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="134:1342" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[114px]" data-node-id="134:1343" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1344" data-name="Icon/sliders">
            <div className="absolute inset-[20%]" data-node-id="134:1345" data-name="Group">
              <div className="absolute inset-[-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup7} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[121px] whitespace-nowrap" data-node-id="134:1349">
          Units and display
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[122px]" data-node-id="134:1350" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1351" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[329px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-right top-[122px] whitespace-nowrap" data-node-id="134:1353">
          Metric
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[155px] w-[291px]" data-node-id="134:1354" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[166px]" data-node-id="134:1355" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1356" data-name="Icon/dumbbell">
            <div className="absolute inset-[30%_15%]" data-node-id="134:1357" data-name="Group">
              <div className="absolute inset-[-10%_-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup8} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[173px] whitespace-nowrap" data-node-id="134:1359">
          Training
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[174px]" data-node-id="134:1360" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1361" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[207px] w-[291px]" data-node-id="134:1363" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[218px]" data-node-id="134:1364" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1365" data-name="Icon/note">
            <div className="absolute inset-[15.06%_15.06%_20%_20%]" data-node-id="134:1366" data-name="Group">
              <div className="absolute inset-[-6.16%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup9} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[225px] whitespace-nowrap" data-node-id="134:1369">
          Journal
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[226px]" data-node-id="134:1370" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1371" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[259px] w-[291px]" data-node-id="134:1373" data-name="Hairline" />
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[270px]" data-node-id="134:1374" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1375" data-name="Icon/moon">
            <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="134:1376" data-name="Group">
              <div className="absolute inset-[-6.2%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup10} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[277px] whitespace-nowrap" data-node-id="134:1378">
          Bedtime and wake
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[278px]" data-node-id="134:1379" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1380" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[240px] not-italic text-[14px] text-[color:var(--muted,#6c6c73)] text-left top-[278px] whitespace-nowrap" data-node-id="134:1382">
          22:50 – 07:10
        </p>
        <div className="absolute bg-[#ffffff00] h-[52px] left-0 top-0 w-[365px]" data-node-id="140:1526" data-name="Hit Account" />
        <div className="absolute bg-[#ffffff00] h-[52px] left-0 top-[52px] w-[365px]" data-node-id="140:1529" data-name="Hit Notifications" />
        <div className="absolute bg-[#ffffff00] h-[52px] left-0 top-[104px] w-[365px]" data-node-id="140:1532" data-name="Hit Units and display" />
        <div className="absolute bg-[#ffffff00] h-[52px] left-0 top-[156px] w-[365px]" data-node-id="140:1535" data-name="Hit Training" />
        <div className="absolute bg-[#ffffff00] h-[52px] left-0 top-[208px] w-[365px]" data-node-id="140:1538" data-name="Hit Journal" />
        <div className="absolute bg-[#ffffff00] h-[52px] left-0 top-[260px] w-[365px]" data-node-id="140:1541" data-name="Hit Bedtime and wake" />
      </a>
      <div className="absolute bg-[var(--carbon,#151515)] h-[5px] left-[129.5px] rounded-[2.5px] top-[839px] w-[134px]" data-node-id="134:1383" data-name="Home indicator" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[56px] left-[14px] top-[778px] w-[365px]" data-node-id="140:1565" data-name="Hit More" />
    </div>
  );
}