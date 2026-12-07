unit Profile;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs, BG, FMX.Objects,
  FMX.Controls.Presentation, FMX.StdCtrls, FMX.Layouts, MPDB, Data.DB, UserSession,
  FMX.MediaLibrary, System.Actions, FMX.ActnList, FMX.StdActns,
  FMX.MediaLibrary.Actions;

type
  TProfileForm = class(TBaseForm)
    Layout1: TLayout;
    userPicture: TImage;
    userFullName: TLabel;
    OpenDialog1: TOpenDialog;
    buttonBack: TImage;
    logOutBtn: TCornerButton;
    ActionList1: TActionList;
    TakePhotoFromLibraryAction1: TTakePhotoFromLibraryAction;
    phoneLabel: TLabel;
    addressLabel: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure userPictureClick(Sender: TObject);
    procedure SyncProfilePicturesFromSource(ASource: TImage);
    procedure SaveCurrentProfilePictureToDB(const AFileName: string);
    procedure ClearAllProfilePictures;
    procedure ClearProfilePicture(AImage: TImage);
    procedure LoadBitmapFromBlobField(AField: TField; AImage: TImage);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure buttonBackClick(Sender: TObject);
  private
  public
    { Public declarations }
  end;

var
  ProfileForm: TProfileForm;

implementation

{$R *.fmx}

uses Home;


procedure TProfileForm.FormCreate(Sender: TObject);
begin

 OpenDialog1.Filter :=
    'Image files|*.png;*.jpg;*.jpeg;*.bmp|' +
    'PNG|*.png|' +
    'JPEG|*.jpg;*.jpeg|' +
    'Bitmap|*.bmp';

end;

procedure TProfileForm.userPictureClick(Sender: TObject);
begin
  if OpenDialog1.Execute then
  begin
    userPicture.Bitmap.LoadFromFile(OpenDialog1.FileName);
    SyncProfilePicturesFromSource(userPicture);
    SaveCurrentProfilePictureToDB(OpenDialog1.FileName);
  end;
end;

procedure TProfileForm.SyncProfilePicturesFromSource(ASource: TImage);
begin
  if not Assigned(ASource) or not Assigned(ASource.Bitmap) or ASource.Bitmap.IsEmpty then
  begin
    ClearAllProfilePictures;
    Exit;
  end;

  if Assigned(userPicture) then
    userPicture.Bitmap.Assign(ASource.Bitmap);
end;

procedure TProfileForm.SaveCurrentProfilePictureToDB(const AFileName: string);
var
  MS: TMemoryStream;
  Bmp: TBitmap;
begin
  if (CurrentUserID = '') or (not FileExists(AFileName)) then
    Exit;

  MS := TMemoryStream.Create;
  Bmp := TBitmap.Create;
  try
    Bmp.LoadFromFile(AFileName);
    Bmp.SaveToStream(MS);
    MS.Position := 0;
      with MPDBDM.KorisnikQuery do
      begin
        Close;
        SQL.Clear;
        SQL.Text :=
          'UPDATE Korisnik ' +
          'SET ProfilnaSlika = :slika ' +
          'WHERE ID = :id';

        ParamByName('id').AsString := CurrentUserID;
        ParamByName('slika').LoadFromStream(MS, ftBlob);
        ExecSQL;
      end;
  finally
    Bmp.Free;
    MS.Free;
  end;
end;

procedure TProfileForm.buttonBackClick(Sender: TObject);
begin
  if Assigned(HomeForm) then
    HomeForm.Show;
  Close;
end;

procedure TProfileForm.ClearAllProfilePictures;
begin
  if Assigned(userPicture) then
    ClearProfilePicture(userPicture);
end;

procedure TProfileForm.ClearProfilePicture(AImage: TImage);
begin
  if Assigned(AImage) then
    AImage.Bitmap := nil;
end;

procedure TProfileForm.LoadBitmapFromBlobField(AField: TField; AImage: TImage);
var
  MS: TMemoryStream;
begin
  if not Assigned(AImage) then
    Exit;

  if not Assigned(AField) or AField.IsNull then
  begin
    ClearProfilePicture(AImage);
    Exit;
  end;

  MS := TMemoryStream.Create;
  try
    TBlobField(AField).SaveToStream(MS);
    MS.Position := 0;
    AImage.Bitmap.LoadFromStream(MS);
  finally
    MS.Free;
  end;
end;

procedure TProfileForm.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := TCloseAction.caFree;
end;

procedure TProfileForm.FormDestroy(Sender: TObject);
begin
  ProfileForm := nil;   // so "if ProfileForm = nil" creates a fresh one next time
end;

end.
