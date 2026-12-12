const assetPathPrefix = "https://www.figma.com/api/mcp/asset/acf093d1-51bf-4653-a822-1847149d3887";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgGlass = `${assetPathPrefix}/6614ec47f6ef77be.svg`;
const imgGroup = `${assetPathPrefix}/d402b08a302c56dc.svg`;
const imgGroup1 = `${assetPathPrefix}/66bc3ed41074ff9b.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgStateDot = `${assetPathPrefix}/d6e05d93c0868b6c.svg`;
const imgGroup2 = `${assetPathPrefix}/25af6221d0ced444.svg`;
const imgGroup3 = `${assetPathPrefix}/1b25cffb069d49e3.svg`;
const imgGroup4 = `${assetPathPrefix}/2c917cc8fdc297ac.svg`;
const imgGroup5 = `${assetPathPrefix}/91f4cc03d0af102a.svg`;
const imgGroup6 = `${assetPathPrefix}/9bc267b00338aa09.svg`;
const imgGroup7 = `${assetPathPrefix}/5c31fa1a8c1089ec.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Health";
};

function TabBar({ className, active = "Health" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:598">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:599" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:600" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:602">
          Today
        </p>
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:603" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:606">
          Train
        </p>
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:607" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:609">
          Fuel
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[222px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:610" data-name="Active" />
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:611" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:613">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:614" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:615" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

type CircleButtonProps = {
  className?: string;
  icon?: "Back" | "Info";
};

function CircleButton({ className, icon = "Back" }: CircleButtonProps) {
  const isInfo = icon === "Info";
  return (
    <div className={className || "relative size-[40px]"} id={isInfo ? "node-131_665" : "node-131_632"}>
      <div className="absolute left-0 size-[40px] top-0" id={isInfo ? "node-131_666" : "node-131_633"} data-name="Glass">
        <div className="absolute inset-[-40%_-60%_-80%_-60%]">
          <img alt="" className="block max-w-none size-full" src={imgGlass} />
        </div>
      </div>
      {icon === "Back" && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:634" data-name="Icon/left">
          <div className="absolute inset-[20%_40%_20%_30%]" data-node-id="131:635" data-name="Group">
            <div className="absolute inset-[-6.67%_-13.33%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup} />
            </div>
          </div>
        </div>
      )}
      {isInfo && (
        <div className="absolute left-[10px] overflow-clip size-[20px] top-[10px]" data-node-id="131:667" data-name="Icon/info">
          <div className="absolute inset-[15%]" data-node-id="131:668" data-name="Group">
            <div className="absolute inset-[-5.71%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup1} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export default function RyftAge() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="134:1165" data-name="RYFT Age">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="134:1166" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="134:1167">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="134:1168" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="134:1169" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <CircleButton className="absolute block cursor-pointer left-[16px] size-[40px] top-[54px]" />
      <CircleButton className="absolute left-[337px] size-[40px] top-[54px]" icon="Info" />
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="134:1187">
        As of Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="134:1188">
        RYFT Age
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[186px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="134:1189" data-name="RYFT Age">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[15px] not-italic text-[52px] text-[color:var(--carbon,#151515)] top-[14px] tracking-[-1.56px] whitespace-nowrap" data-node-id="134:1190">
          28.4
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[131px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[46px] whitespace-nowrap" data-node-id="134:1191">
          years
        </p>
        <div className="absolute bg-[#24a56724] h-[26px] left-[16px] overflow-clip rounded-[13px] top-[88px] w-[273px]" data-node-id="134:1193" data-name="Delta">
          <div className="absolute left-[12px] size-[6px] top-[10px]" data-node-id="137:1029" data-name="State dot">
            <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
          </div>
          <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[22px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[5px] whitespace-nowrap" data-node-id="134:1192">
            2.6 years younger than your calendar age
          </p>
        </div>
        <div className="absolute h-[20px] left-[18px] top-[128px] w-[329px]" data-node-id="134:1194" data-name="Ruler">
          <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[6px] left-0 rounded-[3px] top-[7px] w-[329px]" data-node-id="134:1195" data-name="Track" />
          <div className="absolute bg-[#24a56752] h-[6px] left-0 rounded-[3px] top-[7px] w-[165px]" data-node-id="134:1196" data-name="Band" />
          <div className="absolute bg-[var(--carbon,#151515)] h-[18px] left-[120px] rounded-[2px] top-px w-[4px]" data-node-id="134:1197" data-name="Needle" />
        </div>
        <div className="absolute bg-[var(--muted,#6c6c73)] h-[14px] left-[182px] rounded-[1px] top-[131px] w-[2px]" data-node-id="134:1198" data-name="Calendar age" />
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[156px] whitespace-nowrap" data-node-id="134:1199">
          21
        </p>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[183px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] text-center top-[156px] whitespace-nowrap" data-node-id="134:1200">
          Calendar age 31
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[336px] not-italic text-[10px] text-[color:var(--muted,#6c6c73)] top-[156px] whitespace-nowrap" data-node-id="134:1201">
          41
        </p>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[360px] whitespace-nowrap" data-node-id="134:1202">
        Next update in 6 days
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[284px] left-[14px] overflow-clip rounded-[24px] top-[388px] w-[365px]" data-node-id="134:1203" data-name="What shapes it">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="134:1204">
          What shapes it
        </p>
        <p className="-translate-x-full [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[347px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-right top-[16px] whitespace-nowrap" data-node-id="134:1205">
          in years
        </p>
        <div className="absolute bg-[#24a56724] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[58px]" data-node-id="134:1206" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1207" data-name="Icon/heart">
            <div className="absolute inset-[22.9%_17.46%_17.5%_17.46%]" data-node-id="134:1208" data-name="Group">
              <div className="absolute inset-[-6.71%_-6.15%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup2} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[55px] whitespace-nowrap" data-node-id="134:1210">
          Resting heart rate
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[76px] whitespace-nowrap" data-node-id="134:1211">
          53 bpm
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[103px] w-[291px]" data-node-id="134:1212" data-name="Hairline" />
        <div className="absolute left-[305px] size-[6px] top-[70px]" data-node-id="137:1030" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[315px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[64px] whitespace-nowrap" data-node-id="134:1213">
          −1.4
        </p>
        <div className="absolute bg-[#7862e924] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[118px]" data-node-id="134:1214" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1215" data-name="Icon/moon">
            <div className="absolute inset-[20%_20%_15.46%_15.46%]" data-node-id="134:1216" data-name="Group">
              <div className="absolute inset-[-6.2%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup3} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[115px] whitespace-nowrap" data-node-id="134:1218">
          Sleep
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[136px] whitespace-nowrap" data-node-id="134:1219">
          7h 32m on average
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[163px] w-[291px]" data-node-id="134:1220" data-name="Hairline" />
        <div className="absolute left-[303px] size-[6px] top-[130px]" data-node-id="137:1031" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[313px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[124px] whitespace-nowrap" data-node-id="134:1221">
          −0.9
        </p>
        <div className="absolute bg-[#ff633424] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[178px]" data-node-id="134:1222" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1223" data-name="Icon/run">
            <div className="absolute inset-[12.5%_17.5%_10%_22.5%]" data-node-id="134:1224" data-name="Group">
              <div className="absolute inset-[-5.16%_-6.67%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup4} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[175px] whitespace-nowrap" data-node-id="134:1227">
          Activity
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[196px] whitespace-nowrap" data-node-id="134:1228">
          5.2 h per week
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[223px] w-[291px]" data-node-id="134:1229" data-name="Hairline" />
        <div className="absolute left-[303px] size-[6px] top-[190px]" data-node-id="137:1032" data-name="State dot">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStateDot} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[313px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[184px] whitespace-nowrap" data-node-id="134:1230">
          −0.8
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[238px]" data-node-id="134:1231" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1232" data-name="Icon/wind">
            <div className="absolute inset-[15%_12.5%_15%_15%]" data-node-id="134:1233" data-name="Group">
              <div className="absolute inset-[-5.71%_-5.52%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup5} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[235px] whitespace-nowrap" data-node-id="134:1235">
          VO₂ max
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] top-[256px] whitespace-nowrap" data-node-id="134:1236">
          48 ml/kg/min
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[313px] not-italic text-[15px] text-[color:var(--muted,#6c6c73)] top-[244px] whitespace-nowrap" data-node-id="134:1237">
          +0.5
        </p>
      </div>
      <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[196.5px] not-italic text-[12px] text-[color:var(--muted,#6c6c73)] text-center top-[684px] w-[313px]" data-node-id="134:1238">
        An estimate from your data, not a medical assessment.
      </p>
      <div className="absolute bg-[var(--pure,white)] h-[52px] left-[14px] overflow-clip rounded-[24px] top-[712px] w-[365px]" data-node-id="134:1239" data-name="How it works">
        <div className="absolute bg-[var(--cloud,#f2f2f4)] left-[14px] overflow-clip rounded-[10px] size-[32px] top-[10px]" data-node-id="134:1240" data-name="Icon tile">
          <div className="absolute left-[7px] overflow-clip size-[18px] top-[7px]" data-node-id="134:1241" data-name="Icon/info">
            <div className="absolute inset-[15%]" data-node-id="134:1242" data-name="Group">
              <div className="absolute inset-[-5.71%]">
                <img alt="" className="block max-w-none size-full" src={imgGroup6} />
              </div>
            </div>
          </div>
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[58px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[17px] whitespace-nowrap" data-node-id="134:1245">
          How RYFT Age works
        </p>
        <div className="absolute left-[335px] overflow-clip size-[16px] top-[18px]" data-node-id="134:1246" data-name="Icon/right">
          <div className="absolute inset-[20%_30%_20%_40%]" data-node-id="134:1247" data-name="Group">
            <div className="absolute inset-[-7.5%_-15%]">
              <img alt="" className="block max-w-none size-full" src={imgGroup7} />
            </div>
          </div>
        </div>
      </div>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1412" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1413" data-name="Hit Train" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1414" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1415" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1420" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}