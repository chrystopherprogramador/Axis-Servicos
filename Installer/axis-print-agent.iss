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

[Code]
var
  PaginaTenant: TInputQueryWizardPage;

function ConfigAgente(): String;
begin
  Result := ExpandConstant('{localappdata}\AxisPrintAgent\agent.json');
end;

function TenantSalvo(): String;
var
  Json: AnsiString;
  P, Q: Integer;
  S: String;
begin
  Result := '';
  if not LoadStringFromFile(ConfigAgente(), Json) then Exit;
  S := String(Json);
  P := Pos('"tenant": "', S);
  if P = 0 then Exit;
  S := Copy(S, P + 11, Length(S));
  Q := Pos('"', S);
  if Q > 0 then Result := Lowercase(Copy(S, 1, Q - 1));
end;

procedure InitializeWizard;
begin
  PaginaTenant := CreateInputQueryPage(wpWelcome, 'Cliente Axis',
    'Informe o subdominio do cliente',
    'Ex.: se o Axis e acessado em https://padilha.websamos.com.br, digite: padilha');
  PaginaTenant.Add('Subdominio (tenant):', False);
  PaginaTenant.Values[0] := ExpandConstant('{param:TENANT|}');
  if PaginaTenant.Values[0] = '' then PaginaTenant.Values[0] := TenantSalvo();
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = PaginaTenant.ID then
  begin
    PaginaTenant.Values[0] := Lowercase(Trim(PaginaTenant.Values[0]));
    if PaginaTenant.Values[0] = '' then
    begin
      MsgBox('Informe o subdominio do cliente.', mbError, MB_OK);
      Result := False;
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Tenant, Json: String;
  Atual: AnsiString;
begin
  if CurStep <> ssPostInstall then Exit;
  Tenant := PaginaTenant.Values[0];
  Json := '{"serverUrl": "https://' + Tenant + '.websamos.com.br", "tenant": "' + Tenant + '"}';
  SaveStringToFile(ExpandConstant('{app}\agent.defaults.json'), Json, False);
  // Pareamento antigo apontando para outro servidor (ex.: localhost) e descartado.
  if LoadStringFromFile(ConfigAgente(), Atual) then
    if (Pos('localhost', String(Atual)) > 0) or (Pos('"tenant": "' + Tenant + '"', Lowercase(String(Atual))) = 0) then
      DeleteFile(ConfigAgente());
end;
