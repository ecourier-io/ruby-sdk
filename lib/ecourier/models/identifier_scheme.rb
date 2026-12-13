# frozen_string_literal: true

module Ecourier
  # Scheme portion of a network address. Country prefixes identify national registers.
  module IdentifierScheme
    # Nine-digit D-U-N-S number.
    DUNS = 'DUNS'
    # European Commission directorates.
    EU_NAL = 'EU:NAL'
    # Business Registers Network.
    EU_REID = 'EU:REID'
    # National ministries of economy.
    EU_VAT = 'EU:VAT'
    # Global location number, 13 digits.
    GLN = 'GLN'
    # GS1 identification keys.
    GS1 = 'GS1'
    # International bank account number.
    IBAN = 'IBAN'
    # Legal entity identifier, 20 letters or digits.
    LEI = 'LEI'
    # OpenPeppol service provider identification.
    SPIS = 'SPIS'
    # UBL.BE party identifier.
    UBLBE = 'UBLBE'
    # Andorran VAT.
    AD_VAT = 'AD:VAT'
    # UAE tax identification.
    AE_TIN = 'AE:TIN'
    # Albanian VAT.
    AL_VAT = 'AL:VAT'
    # Statistics Austria company number.
    AT_CID = 'AT:CID'
    # Austrian government number.
    AT_GOV = 'AT:GOV'
    # Austrian enterprise register.
    AT_KUR = 'AT:KUR'
    # Austrian VAT, 2 to 14 letters or digits.
    AT_VAT = 'AT:VAT'
    # Australian business number.
    AU_ABN = 'AU:ABN'
    # Bosnia and Herzegovina VAT.
    BA_VAT = 'BA:VAT'
    # Belgian enterprise number.
    BE_EN = 'BE:EN'
    # Belgian VAT, 2 to 14 letters or digits.
    BE_VAT = 'BE:VAT'
    # Bulgarian VAT.
    BG_VAT = 'BG:VAT'
    # Swiss unique business identifier.
    CH_UIDB = 'CH:UIDB'
    # Swiss VAT.
    CH_VAT = 'CH:VAT'
    # Cypriot VAT.
    CY_VAT = 'CY:VAT'
    # Czech VAT.
    CZ_VAT = 'CZ:VAT'
    # German electronic business address.
    DE_GEBA = 'DE:GEBA'
    # Peppol Leitweg-ID.
    DE_LWID = 'DE:LWID'
    # German VAT, 2 to 14 letters or digits.
    DE_VAT = 'DE:VAT'
    # Danish business number, 8 digits.
    DK_CVR = 'DK:CVR'
    # Danish production unit, 10 digits.
    DK_P = 'DK:P'
    # Danish SE number, DK followed by 8 digits.
    DK_SE = 'DK:SE'
    # Estonian company code.
    EE_CC = 'EE:CC'
    # Estonian VAT.
    EE_VAT = 'EE:VAT'
    # Spanish VAT.
    ES_VAT = 'ES:VAT'
    # Finnish OVT, 0037 followed by 8 digits and up to 5 letters or digits.
    FI_OVT2 = 'FI:OVT2'
    # French electronic address.
    FR_CTC = 'FR:CTC'
    # French business register, 9 digits.
    FR_SIRENE = 'FR:SIRENE'
    # French establishment register, 14 digits.
    FR_SIRET = 'FR:SIRET'
    # French VAT, 2 to 14 letters or digits.
    FR_VAT = 'FR:VAT'
    # UK VAT.
    GB_VAT = 'GB:VAT'
    # Greek VAT.
    GR_VAT = 'GR:VAT'
    # Croatian VAT.
    HR_VAT = 'HR:VAT'
    # Hungarian VAT.
    HU_VAT = 'HU:VAT'
    # Irish VAT.
    IE_VAT = 'IE:VAT'
    # Icelandic kennitala.
    IS_KT = 'IS:KT'
    # Icelandic kennitala number.
    IS_KTNR = 'IS:KTNR'
    # Italian tax code.
    IT_CFI = 'IT:CFI'
    # Italian destination code.
    IT_COD = 'IT:COD'
    # Italian office identifier.
    IT_CUUO = 'IT:CUUO'
    # Italian tax identifier.
    IT_FTI = 'IT:FTI'
    # SECETI object identifier.
    IT_SECETI = 'IT:SECETI'
    # Italian SIA code.
    IT_SIA = 'IT:SIA'
    # Italian VAT, 2 to 14 letters or digits.
    IT_IVA = 'IT:IVA'
    # Japanese qualified invoice issuer number.
    JP_IIN = 'JP:IIN'
    # Japanese corporate number.
    JP_SST = 'JP:SST'
    # Liechtenstein VAT.
    LI_VAT = 'LI:VAT'
    # Lithuanian legal entity code.
    LT_LEC = 'LT:LEC'
    # Lithuanian VAT.
    LT_VAT = 'LT:VAT'
    # Luxembourg legal persons register.
    LU_MAT = 'LU:MAT'
    # Luxembourg VAT.
    LU_VAT = 'LU:VAT'
    # Latvian unified registration number.
    LV_URN = 'LV:URN'
    # Latvian VAT.
    LV_VAT = 'LV:VAT'
    # Monaco VAT.
    MC_VAT = 'MC:VAT'
    # Montenegro VAT.
    ME_VAT = 'ME:VAT'
    # North Macedonian VAT.
    MK_VAT = 'MK:VAT'
    # Maltese VAT.
    MT_VAT = 'MT:VAT'
    # Malaysian electronic invoicing identifier.
    MY_EIF = 'MY:EIF'
    # Nigerian tax identifier.
    NG_TID = 'NG:TID'
    # Dutch chamber of commerce, 8 to 17 digits.
    NL_KVK = 'NL:KVK'
    # Dutch organisation identification number.
    NL_OINO = 'NL:OINO'
    # Dutch VAT.
    NL_VAT = 'NL:VAT'
    # Norwegian organisation number.
    NO_ORG = 'NO:ORG'
    # Norwegian VAT.
    NO_VAT = 'NO:VAT'
    # Oman VAT, OM followed by 10 digits.
    OM_VAT = 'OM:VAT'
    # Polish VAT.
    PL_VAT = 'PL:VAT'
    # Portuguese VAT.
    PT_VAT = 'PT:VAT'
    # Romanian VAT.
    RO_VAT = 'RO:VAT'
    # Serbian VAT.
    RS_VAT = 'RS:VAT'
    # Swedish organisation number, 10 digits.
    SE_ORGNR = 'SE:ORGNR'
    # Singapore unique entity number.
    SG_UEN = 'SG:UEN'
    # Slovenian VAT.
    SI_VAT = 'SI:VAT'
    # Slovak tax identification number.
    SK_DIC = 'SK:DIC'
    # Slovak VAT.
    SK_VAT = 'SK:VAT'
    # San Marino VAT.
    SM_VAT = 'SM:VAT'
    # Turkish VAT.
    TR_VAT = 'TR:VAT'
    # US employer identification number.
    US_EIN = 'US:EIN'
    # Holy See VAT.
    VA_VAT = 'VA:VAT'
  end
end
