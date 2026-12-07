unit MPDB;

interface

uses
  System.SysUtils, System.Classes, FireDAC.Stan.Intf, FireDAC.Stan.Option,
  FireDAC.Stan.Error, FireDAC.UI.Intf, FireDAC.Phys.Intf, FireDAC.Stan.Def,
  FireDAC.Stan.Pool, FireDAC.Stan.Async, FireDAC.Phys, FireDAC.Phys.FB,
  FireDAC.Phys.FBDef, FireDAC.FMXUI.Wait, Data.DB, FireDAC.Comp.Client,
  FireDAC.Stan.Param, FireDAC.DatS, FireDAC.DApt.Intf, FireDAC.DApt,
  FireDAC.Comp.DataSet;

type
  TMPDBDM = class(TDataModule)
    MPConnection1: TFDConnection;
    KorisnikTable: TFDTable;
    KorisnikTableID: TStringField;
    KorisnikTableIME: TStringField;
    KorisnikTablePREZIME: TStringField;
    KorisnikTableEMAIL: TStringField;
    KorisnikTablePASSWORD: TStringField;
    KorisnikTablePASSWORDHASH: TStringField;
    KorisnikTablePASSWORDSALT: TStringField;
    KorisnikTablePROFILNASLIKA: TBlobField;
    KorisnikTableTELEFON: TIntegerField;
    KTSource: TDataSource;
    KorisnikQuery: TFDQuery;
    KQSource: TDataSource;
  private
    { Private declarations }
  public
    { Public declarations }
  end;

var
  MPDBDM: TMPDBDM;

implementation

{%CLASSGROUP 'FMX.Controls.TControl'}

{$R *.dfm}

end.
