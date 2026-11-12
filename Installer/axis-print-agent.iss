; Instalador do Axis Print Agent (Windows). Compilado por build-installers.ps1 com ISCC.
; Instala por usuário (sem administrador), cria atalho e inicia junto com o Windows.
#ifndef Versao
  #define Versao "1.0.0"
#endif
#ifndef Fonte
  #error Informe /DFonte=<pasta do publish win-x64>
#endif
#ifndef Saida
  #define Saida "."
#endif

[Setup]
AppId={{F4DD25CC-C1C6-4CA0-867A-2CB9B41F8F5C}
AppName=Axis Print Agent
AppVersion={#Versao}
AppPublisher=Axis ERP
DefaultDirName={localappdata}\Programs\Axis Print Agent
DefaultGroupName=Axis
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\Axis.PrintAgent\Assets\axis.ico
UninstallDisplayIcon={app}\axis-print-agent.exe
OutputDir={#Saida}
OutputBaseFilename=AxisPrintAgent-Setup-{#Versao}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=force
RestartApplications=no

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Files]
Source: "{#Fonte}\axis-print-agent.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Axis Print Agent"; Filename: "{app}\axis-print-agent.exe"

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "AxisPrintAgent"; ValueData: """{app}\axis-print-agent.exe"""; Flags: uninsdeletevalue

[Run]
Filename: "{app}\axis-print-agent.exe"; Description: "Iniciar o Axis Print Agent agora"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/F /IM axis-print-agent.exe"; Flags: runhidden; RunOnceId: "KillAgent"
