const assetPathPrefix = "https://www.figma.com/api/mcp/asset/31da4a70-6293-49a6-bfc8-73a106499b1f";
const imgIcon = `${assetPathPrefix}/f80c4bd617d3df0c.svg`;
const imgIcon1 = `${assetPathPrefix}/6ebaa4c07ba70e6b.svg`;
const imgIcon2 = `${assetPathPrefix}/dcca9ed0311884e0.svg`;
const imgIcon3 = `${assetPathPrefix}/5bd038798cbb9cd5.svg`;
const imgQuickAdd = `${assetPathPrefix}/b032645a12131fde.svg`;
const imgIcon4 = `${assetPathPrefix}/fbc257a486cd0ef4.svg`;
const imgLight = `${assetPathPrefix}/6f95d7ad04517b45.svg`;
const imgStatus = `${assetPathPrefix}/a87b5adbf4e73108.svg`;
const imgAvatar = `${assetPathPrefix}/6d6758ea97812253.svg`;
const imgIcon5 = `${assetPathPrefix}/7589905d98ad81d5.svg`;
const imgIcon6 = `${assetPathPrefix}/e15b4c8113a9c517.svg`;
const imgIcon7 = `${assetPathPrefix}/2f1ae0705b08a0bd.svg`;
const imgIcon8 = `${assetPathPrefix}/6b999c8d7918e45a.svg`;
const imgIcon9 = `${assetPathPrefix}/3bb41ef0914806a4.svg`;
const imgIcon10 = `${assetPathPrefix}/e962ae176b9c82a8.svg`;
const imgIcon11 = `${assetPathPrefix}/bed0b322beaff958.svg`;
const imgHitQuickAdd = `${assetPathPrefix}/80282225fa1335d1.svg`;

type TabBarProps = {
  className?: string;
  active?: "Fuel";
};

function TabBar({ className, active = "Fuel" }: TabBarProps) {
  return (
    <div className={className || "h-[62px] relative w-[363px]"} data-node-id="131:579">
      <div className="absolute backdrop-blur-[12px] bg-[#ffffffb8] border border-[#ffffffe6] border-solid h-[62px] left-0 overflow-clip rounded-[31px] shadow-[0px_10px_28px_0px_#14141f24] top-0 w-[296px]" data-node-id="131:580" data-name="Tab bar">
        <div className="absolute left-[28px] size-[22px] top-[9px]" data-node-id="131:581" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[39.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:583">
          Today
        </p>
        <div className="absolute left-[100px] size-[22px] top-[9px]" data-node-id="131:584" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon1} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[111.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:587">
          Train
        </p>
        <div className="absolute bg-[#e9e9ed] h-[50px] left-[150px] rounded-[25px] top-[5px] w-[66px]" data-node-id="131:588" data-name="Active" />
        <div className="absolute left-[172px] size-[22px] top-[9px]" data-node-id="131:589" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon2} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[183.5px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:591">
          Fuel
        </p>
        <div className="absolute left-[244px] size-[22px] top-[9px]" data-node-id="131:592" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon3} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[255px] not-italic text-[11px] text-[color:var(--carbon,#151515)] text-center top-[36px] whitespace-nowrap" data-node-id="131:594">
          Health
        </p>
      </div>
      <div className="absolute left-[307px] size-[56px] top-[3px]" data-node-id="131:595" data-name="Quick add">
        <div className="absolute inset-[-32.14%_-50%_-67.86%_-50%]">
          <img alt="" className="block max-w-none size-full" src={imgQuickAdd} />
        </div>
      </div>
      <div className="absolute left-[324px] size-[22px] top-[20px]" data-node-id="131:596" data-name="Icon">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon4} />
      </div>
    </div>
  );
}

export default function Fuel() {
  return (
    <div className="bg-[var(--cloud,#f2f2f4)] border-8 border-[#1b1b1e] border-solid overflow-clip relative rounded-[46px] size-full" data-node-id="116:1024" data-name="Fuel">
      <div className="absolute h-[240px] left-[120px] top-[-140px] w-[300px]" data-node-id="116:1025" data-name="Light">
        <div className="absolute inset-[-25%_-20%]">
          <img alt="" className="block max-w-none size-full" src={imgLight} />
        </div>
      </div>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[36px] not-italic text-[16px] text-[color:var(--carbon,#151515)] top-[20px] tracking-[-0.128px] whitespace-nowrap" data-node-id="116:1026">
        9:41
      </p>
      <div className="absolute bg-[#0b0b0c] h-[34px] left-[136.5px] rounded-[17px] top-[12px] w-[120px]" data-node-id="116:1027" data-name="Island" />
      <div className="absolute h-[14px] left-[300px] top-[22px] w-[62px]" data-node-id="116:1028" data-name="Status">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgStatus} />
      </div>
      <p className="[word-break:break-word] absolute font-['Unbounded:Bold'] font-bold leading-[normal] left-[22px] text-[17px] text-[color:var(--carbon,#151515)] top-[66px] whitespace-nowrap" data-node-id="116:1034">
        RYFT
      </p>
      <a className="absolute block cursor-pointer left-[335px] size-[38px] top-[58px]" data-node-id="116:1035" data-name="Avatar">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgAvatar} />
      </a>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[346px] not-italic text-[12px] text-[color:var(--carbon,#151515)] top-[70px] whitespace-nowrap" data-node-id="116:1036">
        TK
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[22px] not-italic text-[13px] text-[color:var(--muted,#6c6c73)] top-[100px] whitespace-nowrap" data-node-id="116:1037">
        Sat, Dec 12
      </p>
      <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[22px] not-italic text-[32px] text-[color:var(--carbon,#151515)] top-[116px] tracking-[-0.64px] whitespace-nowrap" data-node-id="116:1038">
        Fuel
      </p>
      <TabBar className="absolute h-[62px] left-[14px] top-[776px] w-[363px]" />
      <a className="absolute bg-[var(--pure,white)] block cursor-pointer h-[204px] left-[14px] overflow-clip rounded-[24px] top-[164px] w-[365px]" data-node-id="116:1058" data-name="Daily balance">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] text-left top-[14px] whitespace-nowrap" data-node-id="116:1059">
          Daily balance
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[44px] whitespace-nowrap" data-node-id="116:1060">
          Eaten
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[17px] not-italic text-[#151515] text-[30px] text-left top-[59px] tracking-[-0.9px] whitespace-nowrap" data-node-id="124:489">
          1,845
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[138px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[44px] whitespace-nowrap" data-node-id="116:1122">
          Burned
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[137px] not-italic text-[#151515] text-[30px] text-left top-[59px] tracking-[-0.9px] whitespace-nowrap" data-node-id="124:490">
          2,382
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[40px] left-[124px] top-[46px] w-px" data-node-id="116:1186" data-name="Rectangle" />
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[262px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[44px] whitespace-nowrap" data-node-id="116:1187">
          Remaining
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[261px] not-italic text-[30px] text-[color:var(--carbon,#151515)] text-left top-[59px] tracking-[-0.9px] whitespace-nowrap" data-node-id="124:491">
          537
        </p>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-[40px] left-[248px] top-[46px] w-px" data-node-id="116:1232" data-name="Rectangle" />
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-left top-[114px] whitespace-nowrap" data-node-id="116:1233">
          Protein
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] overflow-clip rounded-[4.5px] top-[117px] w-[176px]" data-node-id="116:1234" data-name="Track">
          <div className="absolute bg-[var(--strain,#ff6334)] h-[9px] left-0 rounded-[4.5px] top-0 w-[123.2px]" data-node-id="116:1235" data-name="Rectangle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[292px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[115px] whitespace-nowrap" data-node-id="116:1236">
          112 / 160 g
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-left top-[141px] whitespace-nowrap" data-node-id="116:1237">
          Carbs
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] overflow-clip rounded-[4.5px] top-[144px] w-[176px]" data-node-id="116:1238" data-name="Track">
          <div className="absolute bg-[var(--carbon,#151515)] h-[9px] left-0 rounded-[4.5px] top-0 w-[134.031px]" data-node-id="116:1239" data-name="Rectangle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[288px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[142px] whitespace-nowrap" data-node-id="116:1240">
          198 / 260 g
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[18px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-left top-[168px] whitespace-nowrap" data-node-id="116:1241">
          Fat
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] h-[9px] left-[84px] overflow-clip rounded-[4.5px] top-[171px] w-[176px]" data-node-id="116:1242" data-name="Track">
          <div className="absolute bg-[#b9b9c2] h-[9px] left-0 rounded-[4.5px] top-0 w-[125.156px]" data-node-id="116:1243" data-name="Rectangle" />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[300px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] text-left top-[169px] whitespace-nowrap" data-node-id="116:1244">
          64 / 90 g
        </p>
      </a>
      <div className="absolute bg-[var(--pure,white)] h-[206px] left-[14px] overflow-clip rounded-[24px] top-[378px] w-[365px]" data-node-id="116:1245" data-name="Meals">
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[18px] not-italic text-[15px] text-[color:var(--carbon,#151515)] top-[14px] whitespace-nowrap" data-node-id="116:1246">
          Meals
        </p>
        <div className="absolute bg-[var(--cloud,#f2f2f4)] content-stretch flex items-center left-[283px] overflow-clip px-[8px] py-[4px] rounded-[99px] top-[12px]" data-node-id="116:1247" data-name="Chip 1,845 kcal">
          <p className="[word-break:break-word] font-['Inter:Medium'] font-medium leading-[normal] not-italic relative shrink-0 text-[10px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="116:1248">
            1,845 kcal
          </p>
        </div>
        <div className="absolute left-[22px] size-[20px] top-[58px]" data-node-id="116:1249" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[58px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[50px] whitespace-nowrap" data-node-id="116:1251">
          Breakfast
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[70px] whitespace-nowrap" data-node-id="116:1252">
          Greek yogurt, berries, oats
        </p>
        <div className="absolute bg-[var(--volt,#d1fa38)] content-stretch flex items-center left-[252px] overflow-clip px-[10px] py-[5px] rounded-[99px] top-[57px]" data-node-id="116:1253" data-name="Chip 420 kcal">
          <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[11px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="116:1254">
            420 kcal
          </p>
        </div>
        <div className="absolute left-[327px] size-[20px] top-[59px]" data-node-id="116:1255" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[95px] w-[289px]" data-node-id="116:1257" data-name="Rectangle" />
        <div className="absolute left-[22px] size-[20px] top-[110px]" data-node-id="116:1258" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon7} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[58px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[102px] whitespace-nowrap" data-node-id="116:1260">
          Lunch
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[122px] whitespace-nowrap" data-node-id="116:1261">
          Chicken bowl, quinoa, vegetables
        </p>
        <div className="absolute bg-[var(--volt,#d1fa38)] content-stretch flex items-center left-[251px] overflow-clip px-[10px] py-[5px] rounded-[99px] top-[109px]" data-node-id="116:1262" data-name="Chip 640 kcal">
          <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[11px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="116:1263">
            640 kcal
          </p>
        </div>
        <div className="absolute left-[327px] size-[20px] top-[111px]" data-node-id="116:1264" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
        </div>
        <div className="absolute bg-[var(--hairline,#e4e4e8)] h-px left-[58px] top-[147px] w-[289px]" data-node-id="116:1266" data-name="Rectangle" />
        <div className="absolute left-[22px] size-[20px] top-[162px]" data-node-id="116:1267" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon5} />
        </div>
        <p className="[word-break:break-word] absolute font-['Inter:Semi_Bold'] font-semibold leading-[normal] left-[58px] not-italic text-[14px] text-[color:var(--carbon,#151515)] top-[154px] whitespace-nowrap" data-node-id="116:1269">
          Dinner
        </p>
        <p className="[word-break:break-word] absolute font-['Inter:Regular'] font-normal leading-[normal] left-[58px] not-italic text-[11px] text-[color:var(--muted,#6c6c73)] top-[174px] whitespace-nowrap" data-node-id="116:1270">
          Salmon, rice, broccoli
        </p>
        <div className="absolute bg-[var(--volt,#d1fa38)] content-stretch flex items-center left-[253px] overflow-clip px-[10px] py-[5px] rounded-[99px] top-[161px]" data-node-id="116:1271" data-name="Chip 785 kcal">
          <p className="[word-break:break-word] font-['Inter:Semi_Bold'] font-semibold leading-[normal] not-italic relative shrink-0 text-[11px] text-[color:var(--carbon,#151515)] whitespace-nowrap" data-node-id="116:1272">
            785 kcal
          </p>
        </div>
        <div className="absolute left-[327px] size-[20px] top-[163px]" data-node-id="116:1273" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon6} />
        </div>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[78px] left-[14px] overflow-clip rounded-[20px] top-[594px] w-[85.25px]" data-node-id="116:1275" data-name="Scan">
        <div className="absolute left-[31.6px] size-[22px] top-[16px]" data-node-id="116:1276" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon8} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[42.6px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-center top-[48px] whitespace-nowrap" data-node-id="116:1280">
          Scan
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[78px] left-[107.25px] overflow-clip rounded-[20px] top-[594px] w-[85.25px]" data-node-id="116:1281" data-name="Search">
        <div className="absolute left-[31.6px] size-[22px] top-[16px]" data-node-id="116:1282" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon9} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[42.6px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-center top-[48px] whitespace-nowrap" data-node-id="116:1285">
          Search
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[78px] left-[200.5px] overflow-clip rounded-[20px] top-[594px] w-[85.25px]" data-node-id="116:1286" data-name="Add food">
        <div className="absolute left-[31.6px] size-[22px] top-[16px]" data-node-id="116:1287" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon10} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[43.1px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-center top-[48px] whitespace-nowrap" data-node-id="116:1290">
          Add food
        </p>
      </div>
      <div className="absolute bg-[var(--pure,white)] h-[78px] left-[293.75px] overflow-clip rounded-[20px] top-[594px] w-[85.25px]" data-node-id="116:1291" data-name="AI log">
        <div className="absolute left-[31.6px] size-[22px] top-[16px]" data-node-id="116:1292" data-name="Icon">
          <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgIcon11} />
        </div>
        <p className="-translate-x-1/2 [word-break:break-word] absolute font-['Inter:Medium'] font-medium leading-[normal] left-[43.1px] not-italic text-[12px] text-[color:var(--carbon,#151515)] text-center top-[48px] whitespace-nowrap" data-node-id="116:1294">
          AI log
        </p>
      </div>
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[21px] top-[782px] w-[66px]" data-node-id="140:1344" data-name="Hit Today" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[93px] top-[782px] w-[66px]" data-node-id="140:1345" data-name="Hit Train" />
      <div className="absolute bg-[#ffffff00] h-[50px] left-[165px] top-[782px] w-[66px]" data-node-id="140:1346" data-name="Hit Fuel" />
      <a className="absolute bg-[#ffffff00] block cursor-pointer h-[50px] left-[237px] top-[782px] w-[66px]" data-node-id="140:1347" data-name="Hit Health" />
      <a className="absolute block cursor-pointer left-[321px] size-[56px] top-[779px]" data-node-id="140:1351" data-name="Hit Quick Add">
        <img alt="" className="absolute block inset-0 max-w-none size-full" src={imgHitQuickAdd} />
      </a>
    </div>
  );
}