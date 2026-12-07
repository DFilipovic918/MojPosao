program MojPosao;

{$R *.dres}

uses
  System.StartUpCopy,
  FMX.Forms,
  BG in 'BG.pas' {BaseForm},
  Login in 'Login.pas' {LoginForm},
  Map in 'Map.pas' {MapForm},
  MPDB in 'MPDB.pas' {MPDBDM: TDataModule},
  Profile in 'Profile.pas' {ProfileForm},
  Home in 'Home.pas' {HomeForm},
  UserSession in 'UserSession.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TLoginForm, LoginForm);
  Application.CreateForm(TMapForm, MapForm);
  Application.CreateForm(TMPDBDM, MPDBDM);
  Application.CreateForm(TProfileForm, ProfileForm);
  Application.CreateForm(THomeForm, HomeForm);
  Application.Run;
end.
