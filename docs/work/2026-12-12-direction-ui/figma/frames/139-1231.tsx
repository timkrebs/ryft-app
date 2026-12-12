const assetPathPrefix = "https://www.figma.com/api/mcp/asset/ffa85eba-897c-4232-b9e4-12c1794b2ed5";
const imgIcon = `${assetPathPrefix}/458e8711a51e9b49.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgGroup = `${assetPathPrefix}/0b9de3b2d6482dbc.svg`;
const imgGroup1 = `${assetPathPrefix}/9e759db23d710c5d.svg`;
const imgGroup2 = `${assetPathPrefix}/9102fe29c79f4473.svg`;
const imgGroup3 = `${assetPathPrefix}/9f545911b650ea84.svg`;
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

export default function NoDeviceTodayMorning() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="139:1231" data-name="No device · Today (morning)">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="139:1232" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="139:1233">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="139:1234" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="139:1235" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="139:1242">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="139:1243" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="139:1244">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="139:1245">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="139:1246">
        Today
      </p>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[58px] left-[14px] overflow-clip rounded-[20px] top-[164px] w-[365px]" data-node-id="139:1247" data-name="Check-in banner">
        <div className="absolute bg-[#d1fa3880] left-[10px] overflow-clip rounded-[12px] size-[38px] top-[10px]" data-node-id="139:1248" data-name="Icon tile">
          <div className="absolute left-[9px] overflow-clip size-[20px] top-[9px]" data-node-id="139:1249" data-name="Icon/sun">
            <div className="absolute inset-[12.5%]" data-node-id="139:1250" data-name="Group">
              <div className="absolute inset-[-5.33%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[60px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[11px] whitespace-nowrap" data-node-id="139:1253">
          Morning check-in
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[60px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[31px] whitespace-nowrap" data-node-id="139:1254">
          Three questions, about 20 seconds.
        </p>
        <div className="absolute left-[335px] overflow-clip size-[20px] top-[19px]" data-node-id="139:1255" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="139:1256" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[172px] left-[14px] overflow-clip rounded-[24px] top-[232px] w-[365px]" data-node-id="139:1258" data-name="Readiness">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="139:1259">
          Readiness
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[289px] overflow-clip rounded-[10px] top-[13px] w-[58px]" data-node-id="139:1261" data-name="Tag Estimate">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[29px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[4px] whitespace-nowrap" data-node-id="139:1260">
            Estimate
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[24px] text-[color:var(--carbon,#151515)] top-[46px] tracking-[-0.36px] whitespace-nowrap" data-node-id="139:1262">
          Moderate to high
        </p>
        <div className="absolute h-[20px] left-[18px] top-[90px] w-[329px]" data-node-id="139:1263" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[329px]" data-node-id="139:1264" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-[171px] rounded-[3px] top-[7px] w-[92px]" data-node-id="139:1265" data-name="Band" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[114px] whitespace-nowrap" data-node-id="139:1266">
          Low
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[183px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[114px] whitespace-nowrap" data-node-id="139:1267">
          Moderate
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-right top-[114px] whitespace-nowrap" data-node-id="139:1268">
          High
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[138px] whitespace-nowrap" data-node-id="139:1269">
          From your recent sleep and training. Check in for a number.
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[112px] left-[14px] overflow-clip rounded-[24px] top-[414px] w-[365px]" data-node-id="139:1270" data-name="Sleep">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="139:1271">
          Sleep
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[18px] not-italic text-[14px] text-[color:var(--carbon,#151515)] text-left top-[44px] whitespace-nowrap" data-node-id="139:1272">
          Nothing recorded for last night
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-left top-[66px] whitespace-nowrap" data-node-id="139:1273">
          Add it by hand. It takes two taps.
        </p>
        <div className="absolute bg-[var(--volt,#d1fa38)] h-[40px] left-[213px] overflow-clip rounded-[20px] top-[40px] w-[134px]" data-node-id="139:1274" data-name="Add sleep">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[67.5px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-center top-[12px] whitespace-nowrap" data-node-id="139:1275">
            Add sleep
          </p>
        </div>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[76px] left-[14px] overflow-clip rounded-[24px] top-[536px] w-[365px]" data-node-id="139:1276" data-name="Strain">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="139:1277">
          Strain
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[20px] left-[224px] overflow-clip rounded-[10px] top-[13px] w-[123px]" data-node-id="139:1279" data-name="Tag From logged workouts">
          <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[61.5px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[4px] whitespace-nowrap" data-node-id="139:1278">
            From logged workouts
          </p>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[44px] whitespace-nowrap" data-node-id="139:1280">
          Yesterday · Strength · 55 min · effort 7
        </p>
      </div>
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[142px] left-[14px] overflow-clip rounded-[24px] top-[622px] w-[365px]" data-node-id="139:1281" data-name="With a device">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="139:1282">
          A watch or ring adds
        </p>
        <div className="absolute left-[18px] overflow-clip size-[14px] top-[44px]" data-node-id="139:1283" data-name="Icon/plus">
          <div className="absolute inset-[20%]" data-node-id="139:1284" data-name="Group">
            <div className="absolute inset-[-8.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[40px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[43px] whitespace-nowrap" data-node-id="139:1286">
          Recovery measured from HRV
        </p>
        <div className="absolute left-[18px] overflow-clip size-[14px] top-[68px]" data-node-id="139:1287" data-name="Icon/plus">
          <div className="absolute inset-[20%]" data-node-id="139:1288" data-name="Group">
            <div className="absolute inset-[-8.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[40px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[67px] whitespace-nowrap" data-node-id="139:1290">
          Sleep stages and a sleep score
        </p>
        <div className="absolute left-[18px] overflow-clip size-[14px] top-[92px]" data-node-id="139:1291" data-name="Icon/plus">
          <div className="absolute inset-[20%]" data-node-id="139:1292" data-name="Group">
            <div className="absolute inset-[-8.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup2} />
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[40px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-left top-[91px] whitespace-nowrap" data-node-id="139:1294">
          Strain from heart rate
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[330px] not-italic text-[13px] text-[color:var(--carbon,#151515)] text-right top-[116px] whitespace-nowrap" data-node-id="139:1295">
          Add a device
        </p>
        <div className="absolute left-[333px] overflow-clip size-[16px] top-[116px]" data-node-id="139:1296" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="139:1297" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup3} />
            </div>
          </div>
        </div>
      </a>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1482" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1483" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1484" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1485" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1490" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}