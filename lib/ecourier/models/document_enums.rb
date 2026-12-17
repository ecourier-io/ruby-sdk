# frozen_string_literal: true

module Ecourier
  # Direction relative to the team.
  module Direction
    # Outgoing document.
    SEND = 'Send'
    # Incoming document.
    RECEIVE = 'Receive'
  end

  # Result of an individual delivery attempt.
  module DocumentAttemptStatus
    # Awaiting transmission.
    PENDING = 'Pending'
    # Transmission completed.
    SUCCESS = 'Success'
    # Validation failed at the receiving access point.
    VALIDATION_ERROR = 'ValidationError'
    # Connection failure during transmission.
    NETWORK_ERROR = 'NetworkError'
    # Address unregistered on the network.
    RECIPIENT_NOT_FOUND = 'RecipientNotFound'
    # Recipient cannot accept this process.
    PROFILE_NOT_SUPPORTED = 'ProfileNotSupported'
    # Sender lacks the registration for this type or profile.
    SENDER_PROFILE_NOT_SUPPORTED = 'SenderProfileNotSupported'
    # Receiving access point certificate expired, revoked or untrusted.
    RECIPIENT_CERTIFICATE_INVALID = 'RecipientCertificateInvalid'
    # Unclassified transmission failure.
    UNKNOWN_ERROR = 'UnknownError'
  end

  # Current document delivery state.
  module DocumentStatus
    # Waiting for delivery.
    PENDING = 'Pending'
    # Incoming document awaiting acknowledgement.
    READY = 'Ready'
    # Delivery completed.
    DELIVERED = 'Delivered'
    # Delivery failed.
    FAILED = 'Failed'
  end

  # Business document kinds returned by the API.
  module DocumentType
    # Response to an application message.
    APPLICATION_RESPONSE = 'ApplicationResponse'
    # Catalogue.
    CATALOGUE = 'Catalogue'
    # Catalogue deletion.
    CATALOGUE_DELETION = 'CatalogueDeletion'
    # Catalogue item specification update.
    CATALOGUE_ITEM_SPECIFICATION_UPDATE = 'CatalogueItemSpecificationUpdate'
    # Catalogue pricing update.
    CATALOGUE_PRICING_UPDATE = 'CataloguePricingUpdate'
    # Catalogue request.
    CATALOGUE_REQUEST = 'CatalogueRequest'
    # Credit against an invoice.
    CREDIT_NOTE = 'CreditNote'
    # Request for payment.
    INVOICE = 'Invoice'
    # Purchase order.
    ORDER = 'Order'
    # Withdrawal of an order.
    ORDER_CANCELLATION = 'OrderCancellation'
    # Amendment to an order.
    ORDER_CHANGE = 'OrderChange'
    # Reply to an order.
    ORDER_RESPONSE = 'OrderResponse'
    # Simple order acknowledgement.
    ORDER_RESPONSE_SIMPLE = 'OrderResponseSimple'
    # Payment reminder.
    REMINDER = 'Reminder'
    # Statement.
    STATEMENT = 'Statement'
    # Utility statement.
    UTILITY_STATEMENT = 'UtilityStatement'
    # Unrecognised document type.
    OTHER = 'Other'
  end

  # Representation originally submitted.
  module SubmissionFormat
    # Native XML submission.
    XML = 'XML'
    # Simplified JSON submission.
    JSON = 'JSON'
  end

  # Payee account formats.
  module AccountSchemeId
    # International bank account number.
    IBAN = 'IBAN'
    # Danish domestic bank account number.
    DK_BBAN = 'DK:BBAN'
  end

  # ISO currency codes for invoice amounts.
  module Currency
    # UAE dirham.
    AED = 'AED'
    # Afghan afghani.
    AFN = 'AFN'
    # Albanian lek.
    ALL = 'ALL'
    # Armenian dram.
    AMD = 'AMD'
    # Angolan kwanza.
    AOA = 'AOA'
    # Argentine peso.
    ARS = 'ARS'
    # Australian dollar.
    AUD = 'AUD'
    # Aruban florin.
    AWG = 'AWG'
    # Azerbaijani manat.
    AZN = 'AZN'
    # Bosnia and Herzegovina convertible mark.
    BAM = 'BAM'
    # Barbados dollar.
    BBD = 'BBD'
    # Bangladeshi taka.
    BDT = 'BDT'
    # Bahraini dinar.
    BHD = 'BHD'
    # Burundian franc.
    BIF = 'BIF'
    # Bermudian dollar.
    BMD = 'BMD'
    # Brunei dollar.
    BND = 'BND'
    # Boliviano.
    BOB = 'BOB'
    # Brazilian real.
    BRL = 'BRL'
    # Bahamian dollar.
    BSD = 'BSD'
    # Bhutanese ngultrum.
    BTN = 'BTN'
    # Botswana pula.
    BWP = 'BWP'
    # Belarusian ruble.
    BYN = 'BYN'
    # Belize dollar.
    BZD = 'BZD'
    # Canadian dollar.
    CAD = 'CAD'
    # Congolese franc.
    CDF = 'CDF'
    # Swiss franc.
    CHF = 'CHF'
    # Chilean peso.
    CLP = 'CLP'
    # Chinese yuan.
    CNY = 'CNY'
    # Colombian peso.
    COP = 'COP'
    # Costa Rican colón.
    CRC = 'CRC'
    # Cuban peso.
    CUP = 'CUP'
    # Cape Verdean escudo.
    CVE = 'CVE'
    # Czech koruna.
    CZK = 'CZK'
    # Djiboutian franc.
    DJF = 'DJF'
    # Danish krone.
    DKK = 'DKK'
    # Dominican peso.
    DOP = 'DOP'
    # Algerian dinar.
    DZD = 'DZD'
    # Egyptian pound.
    EGP = 'EGP'
    # Eritrean nakfa.
    ERN = 'ERN'
    # Ethiopian birr.
    ETB = 'ETB'
    # Euro.
    EUR = 'EUR'
    # Fiji dollar.
    FJD = 'FJD'
    # Falkland Islands pound.
    FKP = 'FKP'
    # Pound sterling.
    GBP = 'GBP'
    # Georgian lari.
    GEL = 'GEL'
    # Ghanaian cedi.
    GHS = 'GHS'
    # Gibraltar pound.
    GIP = 'GIP'
    # Gambian dalasi.
    GMD = 'GMD'
    # Guinean franc.
    GNF = 'GNF'
    # Guatemalan quetzal.
    GTQ = 'GTQ'
    # Guyanese dollar.
    GYD = 'GYD'
    # Hong Kong dollar.
    HKD = 'HKD'
    # Honduran lempira.
    HNL = 'HNL'
    # Haitian gourde.
    HTG = 'HTG'
    # Hungarian forint.
    HUF = 'HUF'
    # Indonesian rupiah.
    IDR = 'IDR'
    # Israeli new shekel.
    ILS = 'ILS'
    # Indian rupee.
    INR = 'INR'
    # Iraqi dinar.
    IQD = 'IQD'
    # Iranian rial.
    IRR = 'IRR'
    # Icelandic króna.
    ISK = 'ISK'
    # Jamaican dollar.
    JMD = 'JMD'
    # Jordanian dinar.
    JOD = 'JOD'
    # Japanese yen.
    JPY = 'JPY'
    # Kenyan shilling.
    KES = 'KES'
    # Kyrgyzstani som.
    KGS = 'KGS'
    # Cambodian riel.
    KHR = 'KHR'
    # Comoro franc.
    KMF = 'KMF'
    # North Korean won.
    KPW = 'KPW'
    # South Korean won.
    KRW = 'KRW'
    # Kuwaiti dinar.
    KWD = 'KWD'
    # Cayman Islands dollar.
    KYD = 'KYD'
    # Kazakhstani tenge.
    KZT = 'KZT'
    # Lao kip.
    LAK = 'LAK'
    # Lebanese pound.
    LBP = 'LBP'
    # Sri Lankan rupee.
    LKR = 'LKR'
    # Liberian dollar.
    LRD = 'LRD'
    # Lesotho loti.
    LSL = 'LSL'
    # Libyan dinar.
    LYD = 'LYD'
    # Moroccan dirham.
    MAD = 'MAD'
    # Moldovan leu.
    MDL = 'MDL'
    # Malagasy ariary.
    MGA = 'MGA'
    # Macedonian denar.
    MKD = 'MKD'
    # Myanmar kyat.
    MMK = 'MMK'
    # Mongolian tugrik.
    MNT = 'MNT'
    # Macanese pataca.
    MOP = 'MOP'
    # Mauritanian ouguiya.
    MRU = 'MRU'
    # Mauritian rupee.
    MUR = 'MUR'
    # Maldivian rufiyaa.
    MVR = 'MVR'
    # Malawian kwacha.
    MWK = 'MWK'
    # Mexican peso.
    MXN = 'MXN'
    # Malaysian ringgit.
    MYR = 'MYR'
    # Mozambican metical.
    MZN = 'MZN'
    # Namibian dollar.
    NAD = 'NAD'
    # Nigerian naira.
    NGN = 'NGN'
    # Nicaraguan córdoba.
    NIO = 'NIO'
    # Norwegian krone.
    NOK = 'NOK'
    # Nepalese rupee.
    NPR = 'NPR'
    # New Zealand dollar.
    NZD = 'NZD'
    # Omani rial.
    OMR = 'OMR'
    # Panamanian balboa.
    PAB = 'PAB'
    # Peruvian sol.
    PEN = 'PEN'
    # Papua New Guinean kina.
    PGK = 'PGK'
    # Philippine peso.
    PHP = 'PHP'
    # Pakistani rupee.
    PKR = 'PKR'
    # Polish złoty.
    PLN = 'PLN'
    # Paraguayan guaraní.
    PYG = 'PYG'
    # Qatari riyal.
    QAR = 'QAR'
    # Romanian leu.
    RON = 'RON'
    # Serbian dinar.
    RSD = 'RSD'
    # Russian ruble.
    RUB = 'RUB'
    # Rwandan franc.
    RWF = 'RWF'
    # Saudi riyal.
    SAR = 'SAR'
    # Solomon Islands dollar.
    SBD = 'SBD'
    # Seychelles rupee.
    SCR = 'SCR'
    # Sudanese pound.
    SDG = 'SDG'
    # Swedish krona.
    SEK = 'SEK'
    # Singapore dollar.
    SGD = 'SGD'
    # Saint Helena pound.
    SHP = 'SHP'
    # Sierra Leonean leone.
    SLE = 'SLE'
    # Somali shilling.
    SOS = 'SOS'
    # Surinamese dollar.
    SRD = 'SRD'
    # South Sudanese pound.
    SSP = 'SSP'
    # São Tomé and Príncipe dobra.
    STN = 'STN'
    # Salvadoran colón.
    SVC = 'SVC'
    # Syrian pound.
    SYP = 'SYP'
    # Swazi lilangeni.
    SZL = 'SZL'
    # Thai baht.
    THB = 'THB'
    # Tajikistani somoni.
    TJS = 'TJS'
    # Turkmenistan manat.
    TMT = 'TMT'
    # Tunisian dinar.
    TND = 'TND'
    # Tongan pa'anga.
    TOP = 'TOP'
    # Turkish lira.
    TRY = 'TRY'
    # Trinidad and Tobago dollar.
    TTD = 'TTD'
    # New Taiwan dollar.
    TWD = 'TWD'
    # Tanzanian shilling.
    TZS = 'TZS'
    # Ukrainian hryvnia.
    UAH = 'UAH'
    # Ugandan shilling.
    UGX = 'UGX'
    # United States dollar.
    USD = 'USD'
    # Uruguayan peso.
    UYU = 'UYU'
    # Uzbekistani sum.
    UZS = 'UZS'
    # Venezuelan digital bolívar.
    VED = 'VED'
    # Venezuelan sovereign bolívar.
    VES = 'VES'
    # Vietnamese dong.
    VND = 'VND'
    # Vanuatu vatu.
    VUV = 'VUV'
    # Samoan tala.
    WST = 'WST'
    # Central African CFA franc.
    XAF = 'XAF'
    # East Caribbean dollar.
    XCD = 'XCD'
    # Caribbean guilder.
    XCG = 'XCG'
    # West African CFA franc.
    XOF = 'XOF'
    # CFP franc.
    XPF = 'XPF'
    # Yemeni rial.
    YER = 'YER'
    # South African rand.
    ZAR = 'ZAR'
    # Zambian kwacha.
    ZMW = 'ZMW'
    # Zimbabwe Gold.
    ZWG = 'ZWG'
  end

  # Document kinds accepted for simplified JSON submission.
  module InvoiceDocumentType
    # New invoice.
    INVOICE = 'Invoice'
    # Credit issued for an earlier invoice.
    CREDIT_NOTE = 'CreditNote'
  end

  # Languages available for rendered labels.
  module Locale
    # Danish.
    DA = 'da'
    # German.
    DE = 'de'
    # English.
    EN = 'en'
    # Norwegian Bokmål.
    NB = 'nb'
    # Swedish.
    SV = 'sv'
  end

  # Transfer codes from UNCL 4461.
  module PaymentMeansCode
    # Credit transfer.
    CREDIT_TRANSFER = '30'
    # Debit transfer.
    DEBIT_TRANSFER = '31'
    # Payment to account.
    PAYMENT_TO_ACCOUNT = '42'
  end

  # VAT categories from UNCL 5305.
  module TaxCategoryCode
    # Standard rate.
    S = 'S'
    # Lower rate.
    AA = 'AA'
    # Zero rate.
    Z = 'Z'
    # Exempt.
    E = 'E'
    # Reverse charge.
    AE = 'AE'
    # Intra-community supply.
    K = 'K'
    # Export.
    G = 'G'
    # Outside the scope of tax.
    O = 'O'
    # Canary Islands general indirect tax.
    L = 'L'
    # Ceuta and Melilla production, services and import tax.
    M = 'M'
  end
end
