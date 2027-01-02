; For one user, so it asks for no administrator.
[Setup]
AppId=local.vault-viewer
AppName=Vault Viewer
AppVersion=0.7.0
AppPublisher=Vault Viewer
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\Vault Viewer
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.19041
UninstallDisplayIcon={app}\vault_viewer.exe
OutputDir=..\dist
OutputBaseFilename=VaultViewer-windows-x64-setup
SetupIconFile=..\icon\app.ico
WizardStyle=modern

[Languages]
Name: "ko"; MessagesFile: "compiler:Languages\Korean.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

; What an older version left would otherwise stay beside the new.
[InstallDelete]
Type: filesandordirs; Name: "{app}\Resources"

[Files]
Source: "..\dist\app\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Tasks]
Name: "desktop"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Icons]
Name: "{autoprograms}\Vault Viewer"; Filename: "{app}\vault_viewer.exe"
Name: "{autodesktop}\Vault Viewer"; Filename: "{app}\vault_viewer.exe"; Tasks: desktop

[Run]
Filename: "{app}\vault_viewer.exe"; Description: "{cm:LaunchProgram,Vault Viewer}"; Flags: nowait postinstall skipifsilent
