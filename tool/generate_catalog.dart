import 'dart:convert';
import 'dart:io';

class ChapterDef {
  final String ataNo;
  final String name;
  final List<String> tasks;

  const ChapterDef(this.ataNo, this.name, this.tasks);
}

String inferTaskType(String description) {
  final lower = description.toLowerCase();
  if (lower.contains('troubleshoot')) {
    return 'Troubleshooting';
  }
  if (lower.contains('replace') ||
      lower.contains('remove') ||
      lower.contains('install') ||
      lower.contains('rig ') ||
      lower.contains('adjust')) {
    return 'R/I';
  }
  if (lower.contains('test') ||
      lower.contains('bite') ||
      lower.contains('align') ||
      lower.contains('operation') ||
      lower.contains('start and shut-down')) {
    return 'Test';
  }
  if (lower.contains('refuel') ||
      lower.contains('defuel') ||
      lower.contains('lubricate') ||
      lower.contains('charge') ||
      lower.contains('drain') ||
      lower.contains('service') ||
      lower.contains('pressurize') ||
      lower.contains('change engine oil') ||
      lower.contains('clean')) {
    return 'Servicing';
  }
  return 'Inspection';
}

String makeCommonKey(String ataNo, String description) {
  final normalized = description
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  return 'ata_${ataNo}_$normalized';
}

const List<ChapterDef> b1Chapters = [
  ChapterDef('05', 'Time limits/Maintenance checks', [
    'Perform preflight/daily check',
    'Perform weekly/service check',
    'Perform A check inspection items',
    'Check aircraft against equipment list',
    'Perform inspection after heavy landing',
    'Perform inspection after lightning strike',
    'Perform inspection after flight through heavy turbulence',
    'Perform inspection after bird strike / FOD event',
    'Review aircraft maintenance logbook and deferred defect records',
  ]),
  ChapterDef('06', 'Dimensions/Areas', [
    'Locate component(s) by zone/station number',
    'Perform symmetry check',
  ]),
  ChapterDef('07', 'Lifting and Shoring', [
    'Assist in: Jack aircraft main or nose wheel',
    'Assist in: Jack complete aircraft',
    'Shore aircraft for structural maintenance',
  ]),
  ChapterDef('08', 'Levelling/Weighing', [
    'Manage leveling of aircraft',
    'Assist in weighing of aircraft',
    'Prepare aircraft weight and balance equipment report',
  ]),
  ChapterDef('09', 'Towing and Taxiing', [
    'Prepare for aircraft towing',
    'Be part of aircraft towing team (on ground)',
    'Inspect nose gear tow fitting and shear pin after towing',
  ]),
  ChapterDef('10', 'Parking and Mooring', [
    'Park, secure and cover aircraft',
    'Secure engine rotor blades',
    'Prepare aircraft for short/long term storage',
  ]),
  ChapterDef('11', 'Placards and Markings', [
    'Check aircraft for correct placards',
    'Check aircraft for correct markings',
  ]),
  ChapterDef('12', 'Servicing', [
    'Refuel aircraft (pressure)',
    'Refuel aircraft (gravity)',
    'Defuel aircraft',
    'Check/adjust tire pressures',
    'Check/replenish hydraulic fluid level',
    'Check/replenish engine oil level',
    'Check/replenish APU oil level',
    'Check/replenish IDG oil level',
    'Check/service landing gear shock strut (oil/nitrogen)',
    'Lubricate aircraft components i.a.w. maintenance schedule',
    'Service potable water and lavatory waste systems',
    'Replenish crew/portable oxygen system',
  ]),
  ChapterDef('20', 'Standard Practices', [
    'Check bonding',
    'Repair faulty wiring',
    'Perform wire crimping, splicing and connector pin replacement',
    'Apply torque loading and safety wire/cotter pin locking',
    'Inspect flexible hoses and rigid tubing installations',
    'Perform torque wrench calibration check and selection',
    'Perform sealant application on access panel / structure',
    'Perform non-destructive dye penetrant inspection',
    'Perform borescope inspection setup and standard check',
  ]),
  ChapterDef('21', 'Air Conditioning', [
    'Check operation of air conditioning system',
    'Replace flow control valve',
    'Replace air conditioning pack component / ACM',
    'Replace pack temperature sensor',
    'Replace cabin pressure controller',
    'Replace outflow valve',
    'Replace safety relief / negative relief valve',
    'Perform operational test of cabin pressurization system',
    'Check operation of avionics ventilation system',
    'Replace avionics cooling blower/extract fan',
    'Clean/replace avionics ventilation air filter',
    'Replace recirculation fan',
    'Replace recirculation air filter / HEPA filter',
    'Replace trim air pressure regulating valve',
    'Replace zone temperature controller',
    'Replace ram air inlet/outlet actuator',
    'Check cargo compartment heating and ventilation system',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('22', 'Auto Flight', [
    'Check flight management systems',
    'Install hydraulically servos',
    'Replace flight control computer / autopilot actuator',
    'Perform BITE test of auto flight system',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('23', 'Communications', [
    'Replace HF/VHF com unit',
    'Check ELT for compliance with regulations',
    'Replace VHF/HF antenna',
    'Replace audio control panel (ACP)',
    'Replace passenger address (PA) amplifier',
    'Replace cockpit voice recorder (CVR)',
    'Perform operational test of CVR and underwater locator beacon',
    'Perform operational test of interphone and PA systems',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('24', 'Electrical Power', [
    'Assist in: Charge Ni-Cad battery',
    'Replace IDG/CSD filter',
    'Remove/install main or APU battery',
    'Check battery compartment and vent system',
    'Remove/install Integrated Drive Generator (IDG)',
    'Remove/install APU starter-generator / AC generator',
    'Replace Generator Control Unit (GCU)',
    'Replace Bus Power Control Unit (BPCU)',
    'Replace Transformer Rectifier Unit (TRU)',
    'Replace static inverter',
    'Replace main AC/DC power contactor',
    'Replace External Power Contactor (EPC)',
    'Inspect external power receptacle and pins',
    'Check operation of emergency generator / RAT electrical system',
    'Check AC and DC load distribution and bus switching',
    'Perform BITE test of electrical power generation system',
    'Check circuit breakers and thermal switches',
    'Replace galley power control relay',
    'Check bonding and grounding straps on electrical racks',
    'Service IDG oil level and check differential pressure indicator',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('25', 'Equipment/Furnishings', [
    'Replace crew seats',
    'Check escape slide pressure',
    'Inspect pilot/co-pilot seat harness and inertia reel',
    'Remove/install passenger seat assembly',
    'Replace passenger seat actuator/recline mechanism',
    'Replace cabin attendant seat',
    'Remove/install escape slide/raft assembly',
    'Inspect emergency equipment in cockpit and cabin',
    'Check portable fire extinguishers, megaphones and PBE',
    'Check life vests and survival kits for expiry and condition',
    'Inspect galley structure, latches and water/electrical connections',
    'Replace galley oven / coffee maker unit',
    'Inspect lavatory compartment furnishings and mirror/shroud',
    'Remove/install overhead stowage bin assembly',
    'Remove/install cabin sidewall or ceiling panel',
    'Inspect cabin floor panels and seat tracks',
    'Check cargo compartment net, straps and restraint system',
    'Inspect cargo loading system rollers, ball mats and locks',
    'Replace cargo power drive unit (PDU)',
    'Perform operational test of cargo loading system',
    'Check first aid kit and emergency medical kit seals',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('26', 'Fire Protection', [
    'Check engine fire bottle contents',
    'Replace fire bottle squib',
    'Remove/install engine or APU fire extinguisher bottle',
    'Inspect engine/APU fire detection loops',
    'Perform operational test of engine and APU fire warning system',
    'Perform operational test of cargo smoke detection system',
    'Check lavatory smoke detector and waste bin extinguisher',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('27', 'Flight Controls', [
    'Perform flaps & slats operation',
    'Functionally test the primary flight controls',
    'Inspect aileron assembly and hinge bearings',
    'Remove/install aileron servo control / actuator',
    'Inspect elevator assembly and attachments',
    'Remove/install elevator servo control / actuator',
    'Inspect rudder assembly and travel limiters',
    'Remove/install rudder actuator / PCU',
    'Inspect spoiler/speedbrake panels and actuators',
    'Remove/install spoiler servo actuator',
    'Inspect THS (Trimmable Horizontal Stabilizer) jackscrew and nut',
    'Lubricate THS actuator and flight control hinges',
    'Inspect flap track, carriages and drive mechanism',
    'Inspect slat tracks, rollers and drive actuators',
    'Remove/install Flap/Slat Control Computer (SFCC/FSEU)',
    'Check flight control cables, pulleys and tension',
    'Perform rigging check on flight control surface',
    'Perform BITE test of flight control computers',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('28', 'Fuel', [
    'Inspect the tank venting system',
    'Drain water from the tank',
    'Perform fuel tank entry safety precautions and ventilation',
    'Inspect fuel tank internal structure and sealant condition',
    'Remove/install fuel tank access cover (manhole door)',
    'Replace fuel boost pump',
    'Replace fuel crossfeed valve / actuator',
    'Replace engine LP fuel shut-off valve',
    'Replace refuel/defuel coupling or valve',
    'Check operation of refuel/defuel control panel',
    'Replace fuel quantity indicating probe / compensator',
    'Perform BITE test of fuel quantity indicating system',
    'Check operation of fuel level sensors and high-level cut-off',
    'Replace fuel transfer valve',
    'Check fuel tank magnetic level indicators (dripsticks)',
    'Perform fuel leak assessment and classification',
    'Perform pressure test of fuel system after component replacement',
    'Inspect fuel vent flame arrestor / surge tank',
    'Check APU fuel feed pump and shut-off valve operation',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('29', 'Hydraulics', [
    'Pressurize/depressurize the hydraulic reservoir',
    'Replace engine-driven pump',
    'Replace electric motor-driven hydraulic pump',
    'Remove/install Power Transfer Unit (PTU)',
    'Inspect Ram Air Turbine (RAT) hydraulic pump and stowage',
    'Replace hydraulic system pressure filter element',
    'Replace hydraulic system return filter element',
    'Replace hydraulic case drain filter element',
    'Inspect filter clogging indicators / differential pressure buttons',
    'Replace hydraulic accumulator or check pre-charge pressure',
    'Replace hydraulic fire shut-off valve',
    'Replace hydraulic priority valve',
    'Replace hydraulic pressure transmitter / switch',
    'Perform operational test of electric hydraulic pumps',
    'Perform operational test of PTU',
    'Inspect hydraulic reservoirs, sight gauges and air pressure',
    'Inspect hydraulic flexible hoses and tubing in wheel well',
    'Perform hydraulic system bleeding after component change',
    'Take hydraulic fluid sample for contamination analysis',
    'Check hydraulic leak rates against AMM limits',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('30', 'Ice and Rain Protection', [
    'Replace anti-ice/de-ice valve',
    'Replace wiper motor',
    'Replace windshield wiper blade and check arm tension',
    'Check operation of wing anti-ice system',
    'Check operation of engine air intake anti-ice system',
    'Perform operational test of pitot/static probe and TAT heating',
    'Perform operational test of windshield heating system',
    'Check heated drain masts and water line heaters',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('31', 'Indicating/Recording Systems', [
    'Replace flight data recorder',
    'Bite test of the ECAM/EICAS',
    'Remove/install cockpit display unit (DU)',
    'Remove/install Display Management Computer (DMC) / symbol generator',
    'Remove/install Flight Warning Computer (FWC)',
    'Remove/install System Data Acquisition Concentrator (SDAC)',
    'Remove/install Digital Flight Data Acquisition Unit (DFDAU)',
    'Check Flight Data Recorder (FDR) underwater locator beacon battery',
    'Replace cockpit clock',
    'Perform lamp/annunciator test in flight compartment',
    'Replace printer paper and test cockpit printer',
    'Download data from Quick Access Recorder (QAR)',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('32', 'Landing Gear', [
    'Perform operational test of the landing gear & doors',
    'Replace brake unit',
    'Remove/install main landing gear wheel assembly',
    'Remove/install nose landing gear wheel assembly',
    'Inspect main and nose landing gear tires for wear and damage',
    'Check brake wear indicator pins under pressure',
    'Bleed hydraulic brake system',
    'Replace brake temperature sensor',
    'Replace anti-skid / brake control valve',
    'Replace wheel speed transducer (tachometer)',
    'Inspect main landing gear shock strut, torque links and side brace',
    'Inspect nose landing gear shock strut and drag brace',
    'Inspect landing gear doors, hinges and actuating cylinders',
    'Replace landing gear uplock / downlock proximity sensor',
    'Rig/adjust landing gear proximity sensor target clearance',
    'Remove/install Landing Gear Control and Interface Unit (LGCIU)',
    'Perform operational test of nose wheel steering system',
    'Replace nose wheel steering servo valve / actuator',
    'Perform operational check of alternate/emergency gear extension',
    'Inspect landing gear retraction actuator and dressed harnesses',
    'Lubricate main and nose landing gear grease points',
    'Check brake accumulator nitrogen pre-charge pressure',
    'Replace parking brake selector valve',
    'Perform BITE test of braking and steering control unit (BSCU)',
    'Check oleo extension dimension against weight chart',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('33', 'Lights', [
    'Replace rotating beacon',
    'Replace landing lights',
    'Replace navigation / position light unit or lamp',
    'Replace strobe / anti-collision light unit',
    'Replace taxi and runway turn-off light',
    'Check operation of cockpit dome, flood and instrument lighting',
    'Check operation of cabin lighting and passenger signs',
    'Perform operational test of interior and exterior emergency lights',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('34', 'Navigation', [
    'Check navigation instruments in the flight compartment',
    'Align IRS system',
    'Remove/install Air Data / Inertial Reference Unit (ADIRU)',
    'Remove/install pitot probe or static port plate',
    'Replace Angle of Attack (AOA) sensor / vane',
    'Replace Total Air Temperature (TAT) sensor',
    'Remove/install Radio Altimeter transceiver or antenna',
    'Remove/install weather radar transceiver or antenna drive',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('35', 'Oxygen', [
    'Inspect on-board oxygen equipment',
    'Replace crew oxygen cylinder',
    'Perform leak check on oxygen connections after replacement',
    'Check crew oxygen mask and regulator operation (test/reset)',
    'Check crew oxygen pressure indication on cockpit display',
    'Inspect chemical oxygen generators in PSU (Passenger Service Unit)',
    'Remove/install chemical oxygen generator',
    'Perform operational test of passenger oxygen mask deployment doors',
    'Inspect portable oxygen bottles and masks in cabin',
    'Check overboard discharge green thermal indicator disc',
    'Replace crew oxygen mask stowage box assembly',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('36', 'Pneumatic Systems', [
    'Replace precooler',
    'Check pneumatic system pressure',
    'Replace engine bleed air pressure regulating valve (PRV)',
    'Replace High Pressure (HP) bleed valve',
    'Replace fan air valve (FAV)',
    'Replace crossbleed valve and check manual/auto operation',
    'Replace APU bleed load valve',
    'Replace bleed air temperature sensor / thermostat',
    'Replace pneumatic overheat detection sensing element',
    'Perform operational test of pneumatic overheat detection system',
    'Remove/install Bleed Monitoring Computer (BMC)',
    'Inspect pneumatic ducts, bellows and V-band clamps',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('38', 'Water/Waste', [
    'Pressurize water tank manually',
    'Replace water tank filter',
    'Drain and flush potable water system',
    'Sterilize/disinfect potable water system',
    'Replace potable water quantity transmitter',
    'Replace water heater in lavatory',
    'Replace lavatory faucet / water shut-off valve',
    'Replace potable water service and drain panel valve',
    'Inspect waste tank and vacuum generator assembly',
    'Replace toilet flush valve / rinse valve assembly',
    'Remove/install toilet bowl assembly / shroud',
    'Clear blockage in vacuum waste line',
    'Perform operational test of vacuum toilet system',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('45', 'Central Maintenance System', [
    'Retrieve data from central maintenance unit',
    'Print out last leg report',
    'Initiate system BITE tests via MCDU / CMC',
    'Review previous legs fault history and ground scan reports',
  ]),
  ChapterDef('49', 'APU', [
    'Start and shut-down the APU',
    'Remove/install the APU',
    'Inspect APU compartment, mounts and fire seals',
    'Replace APU igniter plug / ignition exciter',
    'Replace APU oil filter and magnetic chip detector',
    'Replace APU fuel filter',
    'Remove/install Electronic Control Box (ECB)',
    'Check APU air intake flap actuator operation',
    'Perform borescope inspection of APU compressor and turbine',
    'Perform operational test of APU auto/emergency shutdown',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('51', 'Structures', [
    'Assess any damage on metallic materials (dent/gouge/scratch/crack)',
    'Treat corrosion',
    'Assess damage on composite structure (delamination/disbond)',
    'Perform coin-tap test on honeycomb composite panel',
    'Restore protective primer and paint finish after structural repair',
  ]),
  ChapterDef('52', 'Doors', [
    'Inspect passenger cabin door i.a.w. AMM',
    'Check operation of emergency exits',
    'Check passenger door emergency damper / actuator pressure',
    'Inspect passenger door seals, rollers, hooks and stop fittings',
    'Perform rigging / locking indicator check on passenger door',
    'Check escape slide arming/disarming mechanism on cabin door',
    'Inspect forward and aft cargo doors, seals and hooks',
    'Check operation of cargo door hydraulic actuator and locking',
    'Perform manual opening/closing of cargo door with hand pump',
    'Inspect bulk cargo / avionics access door and latches',
    'Check door proximity sensors and cockpit door open warnings',
    'Inspect cockpit security door, electric strikes and keypad',
    'Perform operational test of cockpit door locking system',
    'Inspect nose landing gear doors and attachment hinges',
    'Inspect main landing gear doors and linkage rods',
    'Inspect service panel access doors and quick-release latches',
    'Lubricate passenger and cargo door mechanisms',
    'Replace damaged door seal section',
    'Check emergency exit hatch weight and seal condition',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('53', 'Fuselage', [
    'Remove/install radome',
    'Check/replace fuselage drain',
    'Inspect fuselage skin panels, lap joints and static ports',
    'Inspect radome lightning diverter strips and moisture seal',
  ]),
  ChapterDef('54', 'Nacelles/Pylons', [
    'Inspect corrosion on pylon',
    'Adjust nacelle cowling latches',
    'Inspect fan cowl and thrust reverser cowl hold-open rods',
    'Inspect pylon-to-wing attachment areas and blowout panels',
  ]),
  ChapterDef('55', 'Stabilizer', [
    'Check horizontal stabilizer attachments',
    'Check vertical stabilizer attachments',
  ]),
  ChapterDef('56', 'Windows', [
    'Inspect cockpit windows',
    'Replace windshield',
    'Inspect cockpit sliding window seal and locking mechanism',
    'Check cabin passenger windows for crazing, scratches and delamination',
    'Remove/install cabin inner window pane (scratch pane)',
    'Remove/install cabin outer structural window panel',
    'Check cockpit window heating electrical connectors and sensor wires',
    'Apply moisture seal around cockpit windshield perimeter',
  ]),
  ChapterDef('57', 'Wings', [
    'Inspect rib',
    'Inspect slats/flaps',
    'Inspect wing leading edge and trailing edge access panels',
    'Inspect wing tip / sharklet / winglet structure and static dischargers',
    'Inspect wing lower skin and fuel tank access door interfaces',
    'Check wing-to-fuselage fairing panels and seals',
  ]),
  ChapterDef('71', 'Power Plant', [
    'Replace engine',
    'Inspect engine mounts',
    'Open and close fan cowls and thrust reverser cowls safely',
    'Inspect engine air intake cowling and acoustic lining',
    'Inspect engine drain mast and collector tank tubes',
    'Perform engine dry motoring / wet motoring run check',
    'Assist in engine ground idle and leak check run',
    'Inspect engine fire seals and firewall bulkheads',
    'Check engine electrical harnesses and pneumatic sense lines',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('72', 'Engine Turbine', [
    'Replace fan blade',
    'Inspect turbine and combustion chamber (borescope check)',
    'Lubricate fan blade roots and check spacer/retainer installation',
    'Inspect LP/HP compressor blades via borescope',
    'Inspect fan spinner cone and acoustic panels',
    'Check LP rotor free rotation and abnormal noise',
    'Blend minor FOD nick on fan blade within AMM limits',
    'Inspect LPT blades through exhaust nozzle',
    'Check engine magnetic chip detectors in sump drains',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('73', 'Fuel and Control', [
    'Replace FCU/MEC/HMU',
    'Clean/replace fuel filters',
    'Remove/install EEC / FADEC unit',
    'Remove/install engine main fuel pump',
    'Remove/install fuel nozzle / injector manifold segment',
    'Replace fuel flow transmitter',
    'Replace fuel/oil heat exchanger (FOHE)',
    'Check fuel filter differential pressure indicator',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('74', 'Ignition Systems', [
    'Perform functional test of the ignition system',
    'Check glow plugs/ignitors',
    'Remove/install ignition exciter box',
    'Remove/install high-tension igniter lead',
    'Inspect igniter plug electrode wear against AMM limits',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('75', 'Air', [
    'Replace HP turbine active clearance control timer',
    'Replace engine anti-ice valve',
    'Remove/install Variable Bleed Valve (VBV) actuator / component',
    'Remove/install Variable Stator Vane (VSV) actuator',
    'Replace LPT/HPT active clearance control valve',
    'Inspect transient bleed valve (TBV) and air ducts',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('76', 'Engine Controls', [
    'Rig thrust lever',
    'Check controls for correct assembly and locking',
    'Inspect thrust control quadrant and autothrottle disconnect switches',
    'Replace thrust lever angle (TLA) resolver / sensor',
    'Check engine master lever / fire shut-off switch operation',
    'Perform BITE test of engine control interface',
    'Check reverse thrust interlock mechanism',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('77', 'Engine Indicating', [
    'Test/replace engine instrument(s)',
    'Check EGT limit',
    'Remove/install EGT thermocouple probe / harness',
    'Remove/install N1 or N2 speed sensor',
    'Remove/install engine vibration accelerometer / sensor',
    'Remove/install T12 / P20 inlet probe',
    'Check engine parameters on ECAM/EICAS during ground run',
    'Perform BITE test of engine vibration monitoring unit (EVMU)',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('78', 'Exhaust', [
    'Replace jet pipe',
    'Inspect/replace thrust reverser cowling',
    'Inspect exhaust cone and mixer nozzle for cracks',
    'Deactivate and reactivate thrust reverser for maintenance',
    'Perform operational test of thrust reverser system',
    'Replace thrust reverser actuator / directional control valve',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('79', 'Oil', [
    'Replace/check filter(s)',
    'Change engine oil',
    'Inspect and clean magnetic chip detectors (MCD) / scavenge screens',
    'Remove/install engine oil quantity transmitter',
    'Replace oil pressure or oil temperature sensor',
    'Remove/install lubrication & scavenge oil pump unit',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('80', 'Starting', [
    'Replace starter',
    'Check cranking speed',
    'Replace starter air valve (SAV)',
    'Check pneumatic starter oil level and replenish',
    'Inspect starter magnetic plug for metal particles',
    'Perform manual override check of starter air valve',
    'Inspect starter V-band clamp and QAD adapter',
    'Troubleshoot faulty system',
  ]),
  ChapterDef('83', 'Accessory Gear Boxes', [
    'Inspect magnetic chip detector',
    'Inspect vibration isolation system',
  ]),
];

void main() {
  var totalTasks = 0;
  final chaptersJson = <Map<String, dynamic>>[];
  final tasksJson = <Map<String, dynamic>>[];

  final mdBuffer = StringBuffer();
  mdBuffer.writeln('# B1 İş Listesi Kontrol Tablosu (Faz 0)');
  mdBuffer.writeln();
  mdBuffer.writeln('Toplam Chapter: **${b1Chapters.length}**');
  mdBuffer.writeln();
  mdBuffer.writeln('| Chapter | ATA No | Chapter Adı | İş Sayısı |');
  mdBuffer.writeln('| --- | --- | --- | --- |');

  for (var i = 0; i < b1Chapters.length; i++) {
    final ch = b1Chapters[i];
    final chapterId = 'b1_ch_${ch.ataNo}';
    chaptersJson.add({
      'id': chapterId,
      'catalog': 'B1',
      'ata_no': ch.ataNo,
      'ad': ch.name,
      'sira': i + 1,
    });

    mdBuffer.writeln('| ${i + 1} | ${ch.ataNo} | ${ch.name} | ${ch.tasks.length} |');

    for (var j = 0; j < ch.tasks.length; j++) {
      totalTasks++;
      final taskNo = j + 1;
      final desc = ch.tasks[j];
      final taskId = 'b1_${ch.ataNo}_${taskNo.toString().padLeft(2, '0')}';
      tasksJson.add({
        'id': taskId,
        'catalog': 'B1',
        'chapter_id': chapterId,
        'no': taskNo,
        'aciklama': desc,
        'uzun_mu': desc.length > 52,
        'ortak_anahtar': makeCommonKey(ch.ataNo, desc),
        'is_tipi': inferTaskType(desc),
      });
    }
  }

  mdBuffer.writeln('| | **TOPLAM** | **46 Chapter** | **$totalTasks** |');
  mdBuffer.writeln();
  mdBuffer.writeln('## Tüm İşler (Chapter Bazında)');
  mdBuffer.writeln();

  for (final ch in b1Chapters) {
    mdBuffer.writeln('### ATA ${ch.ataNo} — ${ch.name} (${ch.tasks.length} iş)');
    mdBuffer.writeln();
    mdBuffer.writeln('| No | Açıklama | İş Tipi | Ortak Anahtar |');
    mdBuffer.writeln('| --- | --- | --- | --- |');
    for (var j = 0; j < ch.tasks.length; j++) {
      final desc = ch.tasks[j];
      mdBuffer.writeln(
        '| ${j + 1} | $desc | ${inferTaskType(desc)} | `${makeCommonKey(ch.ataNo, desc)}` |',
      );
    }
    mdBuffer.writeln();
  }

  if (b1Chapters.length != 46 || totalTasks != 441) {
    stderr.writeln(
      'ERROR: Expected 46 chapters and 441 tasks, got ${b1Chapters.length} chapters and $totalTasks tasks!',
    );
    exit(1);
  }

  final b1Catalog = {
    'kod': 'B1',
    'surum': 1,
    'ad': 'B1.1 OJT Record Form',
    'aciklama': 'Uçak Bakım Teknisyeni B1 Deneyim / OJT Kayıt Defteri (46 Chapter · 441 İş)',
    'aktif_mi': true,
    'chapters': chaptersJson,
    'tasks': tasksJson,
  };

  final b2Catalog = {
    'kod': 'B2',
    'surum': 1,
    'ad': 'B2 OJT Record Form (Yakında)',
    'aciklama': 'Avionik B2 Deneyim / OJT Kayıt Defteri (Yakında)',
    'aktif_mi': false,
    'chapters': <Map<String, dynamic>>[],
    'tasks': <Map<String, dynamic>>[],
  };

  Directory('assets/catalogs').createSync(recursive: true);
  Directory('docs').createSync(recursive: true);

  File('assets/catalogs/catalog_b1_v1.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(b1Catalog),
  );
  File('assets/catalogs/catalog_b2_v1.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(b2Catalog),
  );
  File('docs/b1_is_listesi_kontrol_tablosu.md').writeAsStringSync(
    mdBuffer.toString(),
  );

  stdout.writeln(
    'Generated B1 catalog with ${b1Chapters.length} chapters and $totalTasks tasks.',
  );
}
