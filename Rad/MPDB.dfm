object MPDBDM: TMPDBDM
  Height = 480
  Width = 640
  object MPConnection1: TFDConnection
    Params.Strings = (
      'Database=D:\MojPosaoDB\MOJPOSAODB.FDB'
      'User_Name=SYSDBA'
      'Password=masterkey'
      'DriverID=FB')
    Connected = True
    Left = 32
    Top = 24
  end
  object KorisnikTable: TFDTable
    Active = True
    IndexFieldNames = 'ID'
    Connection = MPConnection1
    ResourceOptions.AssignedValues = [rvEscapeExpand]
    TableName = 'KORISNIK'
    Left = 32
    Top = 80
    object KorisnikTableID: TStringField
      FieldName = 'ID'
      Origin = 'ID'
      ProviderFlags = [pfInUpdate, pfInWhere, pfInKey]
      Required = True
      Size = 30
    end
    object KorisnikTableIME: TStringField
      FieldName = 'IME'
      Origin = 'IME'
      Required = True
    end
    object KorisnikTablePREZIME: TStringField
      FieldName = 'PREZIME'
      Origin = 'PREZIME'
      Required = True
    end
    object KorisnikTableEMAIL: TStringField
      FieldName = 'EMAIL'
      Origin = 'EMAIL'
      Required = True
      Size = 50
    end
    object KorisnikTablePASSWORD: TStringField
      FieldName = 'PASSWORD'
      Origin = '"PASSWORD"'
      Required = True
      Size = 30
    end
    object KorisnikTablePASSWORDHASH: TStringField
      FieldName = 'PASSWORDHASH'
      Origin = 'PASSWORDHASH'
      Size = 64
    end
    object KorisnikTablePASSWORDSALT: TStringField
      FieldName = 'PASSWORDSALT'
      Origin = 'PASSWORDSALT'
      Size = 64
    end
    object KorisnikTablePROFILNASLIKA: TBlobField
      FieldName = 'PROFILNASLIKA'
      Origin = 'PROFILNASLIKA'
    end
    object KorisnikTableTELEFON: TIntegerField
      FieldName = 'TELEFON'
      Origin = 'TELEFON'
      Required = True
    end
  end
  object KTSource: TDataSource
    DataSet = KorisnikTable
    Left = 32
    Top = 136
  end
  object KorisnikQuery: TFDQuery
    Active = True
    Connection = MPConnection1
    SQL.Strings = (
      'Select * from Korisnik ')
    Left = 32
    Top = 184
  end
  object KQSource: TDataSource
    DataSet = KorisnikQuery
    Left = 32
    Top = 240
  end
end
