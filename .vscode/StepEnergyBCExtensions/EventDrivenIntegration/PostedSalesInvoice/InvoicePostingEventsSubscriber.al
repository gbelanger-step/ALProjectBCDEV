codeunit 50197 "EventGridIntegrationSubscriber"
{
    Permissions = TableData "Sales Invoice Header" = R,
                  TableData "Sales Cr.Memo Header" = R,
                  TableData "Customer" = R;

    local procedure BuildPayload(SalesHeader: Record "Sales Invoice Header"): Text
    var
        JsonArray: JsonArray;
        DataJsonObject: JsonObject;
        FullPayloadJsonObject: JsonObject;
        JsonData: Text;
        ModifiedJsonData: Text;
        MyUniqueid: Text;
        MyDateTime: DateTime;
        FormattedDateTimeTxt: Text;
        QuoteChar: Text;
        BillToNo: Code[20];
        Ok: Boolean;
        SalesLCY: Decimal;
        BalanceLCY: Decimal;
        BalanceDueLCY: Decimal;      

    begin 

        // Get current DateTime in UTC
        MyDateTime := CreateDateTime(Today(), Time());
        FormattedDateTimeTxt := Format(MyDateTime, 0, '<Standard Format,9>');
        
        MyUniqueid := CreateGuid();
        
        BillToNo := SalesHeader."Bill-to Customer No.";
        Ok := RetrieveCustomerBalances(BillToNo, SalesLCY, BalanceLCY, BalanceDueLCY);

        DataJsonObject.Add('invoice_id', SalesHeader."No.");
        DataJsonObject.Add('customer', SalesHeader."Bill-to Name");
        DataJsonObject.Add('customer_no', SalesHeader."Bill-to Customer No.");      
        DataJsonObject.Add('source_code', SalesHeader."Source Code");
        DataJsonObject.Add('posting_date', DateToIsoText(SalesHeader."Posting Date"));
        DataJsonObject.Add('sales_lcy', SalesLCY);
        DataJsonObject.Add('balance_lcy', BalanceLCY);
        DataJsonObject.Add('balance_due_lcy', BalanceDueLCY);
        DataJsonObject.Add('customer_balance_refreshed', Ok);

        FullPayloadJsonObject.Add('id', MyUniqueid);
        FullPayloadJsonObject.Add('type', 'SalesInvoicePosted');
        FullPayloadJsonObject.Add('subject', 'Business Central SalesInvoice Posted/' + SalesHeader."No.");
        FullPayloadJsonObject.Add('time', FormattedDateTimeTxt);
        FullPayloadJsonObject.Add('specversion', '1.0');
        FullPayloadJsonObject.Add('datacontenttype', 'application/json');
        FullPayloadJsonObject.Add('data', DataJsonObject);
        FullPayloadJsonObject.Add('source', 'https://bc.step-es.com/PROD/');
     
         JsonArray.Add(FullPayloadJsonObject); // Add object to array

        // Add other necessary fields as required
        JsonArray.WriteTo(JsonData);
  
        exit(JsonData);
    end;

    local procedure BuildPayload(SalesCrMemoHeader: Record "Sales Cr.Memo Header"): Text
    var
        JsonArray: JsonArray;
        DataJsonObject: JsonObject;
        FullPayloadJsonObject: JsonObject;
        JsonData: Text;
        ModifiedJsonData: Text;
        MyUniqueid: Text;
        MyDateTime: DateTime;
        FormattedDateTimeTxt: Text;
        QuoteChar: Text;
        BillToNo: Code[20];
        Ok: Boolean;
        SalesLCY: Decimal; 
        BalanceLCY: Decimal; 
        BalanceDueLCY: Decimal; 
    begin 

        // Get current DateTime in UTC
        MyDateTime := CreateDateTime(Today(), Time());
        FormattedDateTimeTxt := Format(MyDateTime, 0, '<Standard Format,9>');
        
        MyUniqueid := CreateGuid();

        BillToNo := SalesCrMemoHeader."Bill-to Customer No.";
        Ok := RetrieveCustomerBalances(BillToNo, SalesLCY, BalanceLCY, BalanceDueLCY);

        DataJsonObject.Add('invoice_id', SalesCrMemoHeader."No.");
        DataJsonObject.Add('customer', SalesCrMemoHeader."Bill-to Name"); 
        DataJsonObject.Add('customer_no', SalesCrMemoHeader."Bill-to Customer No.");     
        DataJsonObject.Add('source_code', SalesCrMemoHeader."Source Code");
        DataJsonObject.Add('posting_date', DateToIsoText(SalesCrMemoHeader."Posting Date"));
        DataJsonObject.Add('sales_lcy', SalesLCY);
        DataJsonObject.Add('balance_lcy', BalanceLCY);
        DataJsonObject.Add('balance_due_lcy', BalanceDueLCY);
        DataJsonObject.Add('customer_balance_refreshed', Ok);

        FullPayloadJsonObject.Add('id', MyUniqueid);
        FullPayloadJsonObject.Add('type', 'SalesCreditMemoPosted');
        FullPayloadJsonObject.Add('subject', 'Business Central SalesCreditMemo Posted/' + SalesCrMemoHeader."No.");
        FullPayloadJsonObject.Add('time', FormattedDateTimeTxt);
        FullPayloadJsonObject.Add('specversion', '1.0');
        FullPayloadJsonObject.Add('datacontenttype', 'application/json');
        FullPayloadJsonObject.Add('data', DataJsonObject);
        FullPayloadJsonObject.Add('source', 'https://bc.step-es.com/PROD/');
     
         JsonArray.Add(FullPayloadJsonObject); // Add object to array

        // Add other necessary fields as required
        JsonArray.WriteTo(JsonData);
  
        exit(JsonData);
    end;

    
    local procedure RetrieveCustomerBalances(BillToNo: Code[20]; var  SalesLCY: Decimal; var BalanceLCY: Decimal; var BalanceDueLCY: Decimal): Boolean
    var
        Customer: Record Customer;
          
    begin       
        SalesLCY := 0; BalanceLCY := 0; BalanceDueLCY := 0;
        
        if BillToNo = '' then
            exit(false);

        if Customer.Get(BillToNo) then begin
            // Ensure rollups are current at this point
            Customer.CalcFields("Sales (LCY)", "Balance (LCY)", "Balance Due (LCY)");
            SalesLCY := Customer."Sales (LCY)";
            BalanceLCY := Customer."Balance (LCY)";
            BalanceDueLCY := Customer."Balance Due (LCY)";           
        end;
         exit(true);
    end;

local procedure DateToIsoText(D: Date): Text
var
    DayNum: Integer;
    MonthNum: Integer;
    YearNum: Integer;
    DayTxt: Text;
    MonthTxt: Text;
begin

    //DATE2DMY(D, DayNum);
    YearNum := System.Date2DMY(D, 3 );
    MonthNum := System.Date2DMY(D, 2 );
    DayNum := System.Date2DMY(D, 1 );

    if DayNum < 10 then
        DayTxt := '0' + Format(DayNum)
    else
        DayTxt := Format(DayNum);

    if MonthNum < 10 then
        MonthTxt := '0' + Format(MonthNum)
    else
        MonthTxt := Format(MonthNum);

    exit(Format(YearNum) + '-' + MonthTxt + '-' + DayTxt);
end;

    [EventSubscriber(ObjectType::Codeunit, CodeUnit::"Sales-Post", 'OnAfterPostSalesDoc', '', false, false)]
    local procedure OnAfterPostSalesInvoice(
        var SalesHeader: Record "Sales Header";
        var GenJnlPostLine: Codeunit "Gen. Jnl.-Post Line";
        SalesShptHdrNo: Code[20];
        RetRcpHdrNo: Code[20];
        SalesInvHdrNo: Code[20];
        SalesCrMemoHdrNo: Code[20]; 
        CommitIsSuppressed: Boolean;
        InvtPickPutaway: Boolean;
        var CustLedgerEntry: Record "Cust. Ledger Entry";
        WhseShip: Boolean;
        WhseReceiv: Boolean;
        PreviewMode: Boolean)

        var SIH: Record "Sales Invoice Header";
            SCMH: Record "Sales Cr.Memo Header";
            ok: Boolean;
            err: Text;


    begin;        
// Posted Sales Invoice (if any)
        if SalesInvHdrNo <> '' then begin
            if SIH.Get(SalesInvHdrNo) then begin
                LogInfo(
                    'AFTER_POST_SI_START',
                    StrSubstNo('After-post integration processing started for Sales Invoice %1.', SIH."No."),
                    'DocumentType', 'Invoice',
                    'PostedNo', SIH."No.");

                ok := TryDoAfterPostingWorkForInvoice(SIH, err);
                if ok then
                    LogInfo(
                        'AFTER_POST_SI_SUCCESS',
                        StrSubstNo('After-post integration processing succeeded for Sales Invoice %1.', SIH."No."),
                        'DocumentType', 'Invoice',
                        'PostedNo', SIH."No.")
                else
                    LogWarn(
                        'AFTER_POST_SI_FAIL',
                        StrSubstNo('After-post integration processing failed for Sales Invoice %1. Error: %2', SIH."No.", err),
                        'DocumentType', 'Invoice',
                        'PostedNo', SIH."No.");
            end             
        end
        else 
        begin 
            // Posted Sales Credit Memo (if any)
            if SalesCrMemoHdrNo <> '' then begin
                if SCMH.Get(SalesCrMemoHdrNo) then begin
                    LogInfo(
                        'AFTER_POST_CM_START',
                        StrSubstNo('After-post integration processing started for Sales Credit Memo %1.', SCMH."No."),
                        'DocumentType', 'CreditMemo',
                        'PostedNo', SCMH."No.");

                    ok := TryDoAfterPostingWorkForCrMemo(SCMH, err);
                    if ok then
                        LogInfo(
                            'AFTER_POST_CM_SUCCESS',
                            StrSubstNo('After-post integration processing succeeded for Sales Credit Memo %1.', SCMH."No."),
                            'DocumentType', 'CreditMemo',
                            'PostedNo', SCMH."No.")
                    else
                        LogWarn(
                            'AFTER_POST_CM_FAIL',
                            StrSubstNo('After-post integration processing failed for Sales Credit Memo %1. Error: %2', SCMH."No.", err),
                            'DocumentType', 'CreditMemo',
                            'PostedNo', SCMH."No.");
           
                end;
            end;
        end;
    end;

    
// ========== INVOICE ==========
    //[TryFunction]
    local procedure TryDoAfterPostingWorkForInvoice(SalesInvHeader: Record "Sales Invoice Header"; var Err: Text): Boolean
        var EventGridURL: Text;
        Payload: Text;
        OK: Boolean;
    begin

        GetEventGridURL(EventGridURL, 'SalesInvoicePosted');
        Payload := BuildPayload(SalesInvHeader);
        OK := SendToEventGrid('Invoice', SalesInvHeader."No.", Payload, EventGridURL);
        
        if ok then
            exit(true)
        else
            exit(false);    
    end;

    // ========== CREDIT MEMO ==========
    //[TryFunction]
    local procedure TryDoAfterPostingWorkForCrMemo(SalesCrMemoHeader: Record "Sales Cr.Memo Header"; var Err: Text): Boolean
    var EventGridURL: Text;
    Payload: Text;
    OK: Boolean;
    begin
        GetEventGridURL(EventGridURL, 'SalesInvoicePosted');
        Payload := BuildPayload(SalesCrMemoHeader);

        OK := SendToEventGrid('Credit Memo', SalesCrMemoHeader."No.", Payload, EventGridURL);
        if ok then
            exit(true)
        else
            exit(false);
    end;

// original code

local procedure GetEventGridURL(var EventGridURL: Text; EventGridTopic: Text)
    var EnvInfo: Codeunit "Environment Information";
        Storage: Codeunit "EventGrid Secure Storage"; 
        EnvName: Text;            
        EventGridTopicEndpointURL: Text;
        url: Text;        
        posScheme: Integer;
        withoutScheme: Text;
        firstSlashAfterHost: Integer;
        pathRemainder: Text;
        secondSlashInPath: Integer;
 
        begin 
        if EventGridTopic = 'SalesInvoicePosted' then
            EventGridTopicEndpointURL := 'topics/SalesInvoicePosting:publish?api-version=2023-06-01-preview';
        
        url := GetUrl(ClientType::Web, CompanyName, ObjectType::Page, Page::"Customer Card");
       
        // 1) Strip the scheme if present (e.g., "https://")
        posScheme := StrPos(Url, '://');
        if posScheme > 0 then
            withoutScheme := CopyStr(Url, posScheme + 3) // after "://"
        else
            withoutScheme := Url;

        // 2) Find the first "/" after the host: "host/<here>..."
        firstSlashAfterHost := StrPos(withoutScheme, '/');
        if firstSlashAfterHost = 0 then
        begin 
            LogWarn(
                'Retrieval of Environment Failed',
                StrSubstNo('Retrieval of the Environment from the URL failed %1.',Url),
                'DocumentType', 'URL',
                'PostedNo', 'no path -> no environment part'
                ); // no path -> no environment part
            EnvName := 'DEV';       
        end
        else begin 
            pathRemainder := CopyStr(withoutScheme, firstSlashAfterHost + 1);
            secondSlashInPath := StrPos(pathRemainder, '/');
            if secondSlashInPath = 0 then
                EnvName := pathRemainder
            else 
                EnvName := CopyStr(pathRemainder, 1, secondSlashInPath - 1)
        end;
    
        if EnvName = 'PROD' then
            EventGridURL := storage.GetEventGridURLPROD()
        else if EnvName = 'DEV' then    
            EventGridURL := storage.GetEventGridURLDEV()
        else if EnvName = 'TEST' then
            EventGridURL := storage.GetEventGridURLTEST()
        else if EnvName = 'PRE_PROD' then
            EventGridURL := storage.GetEventGridURLPRE_PROD()
        else
        EventGridURL := storage.GetEventGridURLDEV(); // Default to DEV if unknown  

        EventGridURL := EventGridURL + EventGridTopicEndpointURL;  

    end;
  
local procedure SendToEventGrid(DocumentType: Text; PostedNo: Text;Payload: Text; EventGridURL: Text): Boolean 
var
    Client: HttpClient;
    HttpRequestMessage: HttpRequestMessage;
    RequestHeaders: HttpHeaders;
    Content: HttpContent;
    ContentHeaders: HttpHeaders;
    HttpResponse: HttpResponseMessage;
    Token: SecretText;
    AuthorizationHeaderValue: SecretText;  
    ResponseText: Text;
    StatusCode: Integer;
    ReasonPhrase: Text; 
    ContentAsTextOK: Boolean;
    ContentAsText: Text;
    HeaderValuesList: List of [Text];
    Success: Boolean;
    ValueText: Text;
    
begin 

        Token := GetOAuthToken();
        AuthorizationHeaderValue := SecretText.SecretStrSubstNo('Bearer %1', Token);

        // This shows how you can set or change HTTP content headers in your request
        Content.GetHeaders(ContentHeaders);
        
        if Payload <> '' then
            Content.WriteFrom(Payload)          
        else Begin 
            LogErr(
                'Integration_Payload_Empty',
                StrSubstNo('EventGrid CloudEvents requires a JSON array of events. Payload is empty.'),
                'DocumentType', DocumentType,
                'PostedNo', PostedNo
                );
            exit(false);            
        End;
        if ContentHeaders.Contains('Content-Type') then ContentHeaders.Remove('Content-Type');
        ContentHeaders.Add('Content-Type', 'application/cloudevents-batch+json; charset=utf-8');

        Success := ContentHeaders.GetValues('Content-Type',HeaderValuesList);
        
        if Success then begin
            // Iterate through the list to process each value
            LogInfo(
                'Integration_Payload_Headers_Content_Type',
                StrSubstNo('EventGrid CloudEvents Content-Type header values: %1', HeaderValuesList.Count),
                'DocumentType', DocumentType,
                'PostedNo', PostedNo
                );
            foreach ValueText in HeaderValuesList do begin    
                LogInfo(
                'Integration_Payload_Headers_Content_Type_Value',
                StrSubstNo('EventGrid CloudEvents Content-Type header value: %1', ValueText),
                'DocumentType', DocumentType,
                'PostedNo', PostedNo
                );
            end;
        end
        else begin
            Message('Header "%1" not found or has no values', 'Content-Type');
            LogErr(
                'Integration_Payload_Headers_Content_Type_Not_Found',
                StrSubstNo('Header "%1" not found or has no values', 'Content-Type'),
                'DocumentType', DocumentType,
                'PostedNo', PostedNo
                );
                exit(false);
        end;
        
        HttpRequestMessage.GetHeaders(RequestHeaders);   
      
        if RequestHeaders.Contains('Authorization') then RequestHeaders.Remove('Authorization');
       
        RequestHeaders.Add('Authorization', AuthorizationHeaderValue); 
        RequestHeaders.Add('Accept', 'application/json'); 
       
        HttpRequestMessage.Method := 'POST';
        HttpRequestMessage.SetRequestUri(EventGridURL);
        HttpRequestMessage.Content(Content);
        ContentAsTextOK := HttpRequestMessage.Content.ReadAs(ContentAsText);  

        if not Client.Send(HttpRequestMessage, HttpResponse) then begin
            LogErr(
                'Integration_HTTP Request_Failed',
                StrSubstNo('EventGrid CloudEvents Failed to send HTTP request to Event Grid.'),
                'DocumentType', DocumentType,
                'PostedNo', PostedNo
                );
            exit(false);
        end;
        if not HttpResponse.IsSuccessStatusCode then begin
            HttpResponse.Content.ReadAs(ResponseText);
            StatusCode := HttpResponse.HttpStatusCode();
            ReasonPhrase := HttpResponse.ReasonPhrase();
           
             LogErr(
                'Integration_HTTP Request_Failed',
                StrSubstNo('Event Grid External service request failed with status code %1: %2. Details: %3', StatusCode, ReasonPhrase, ResponseText),
                'DocumentType', DocumentType,
                'PostedNo', PostedNo
                );
            exit(false);
        end else begin
            // Optionally, read the response content if needed
            HttpResponse.Content.ReadAs(ResponseText);            
            LogInfo(
                'Integration_HTTP Request_Succeeded',
                StrSubstNo('Event Grid request succeeded. Response: %1', ResponseText),
                'DocumentType', DocumentType,
                'PostedNo', PostedNo
                );
            exit(true);
        end;  
end;

 local procedure GetOAuthToken(): SecretText
var
    Storage: Codeunit "EventGrid Secure Storage";    
    ClientID: Text;
    ClientSecret: SecretText;
    TenantID: Text;
    AccessTokenURL: Text;
    OAuth2: Codeunit OAuth2;
    Scopes: List of [Text];
    AccessToken: SecretText;

    ClientSecretText: Text;
begin
    
    ClientID := Storage.GetClientId();
    ClientSecretText := Storage.GetClientSecret();    
    AccessTokenURL := Storage.GetEventGridTokenURL(); 
    Scopes.Add(Storage.GetEventGridScope()); 

    ClientSecret := ClientSecretText;

    if not OAuth2.AcquireTokenWithClientCredentials(
         ClientID, ClientSecret, AccessTokenURL, '', Scopes, AccessToken)
    then
        Error('Failed to get access token: %1', GetLastErrorText());

    exit(AccessToken);
end;

    // -----------------------------
    // TELEMETRY HELPERS (extended signature)
    // -----------------------------
    local procedure LogInfo(EventId: Text; Message: Text; Dim1: Text; Val1: Text; Dim2: Text; Val2: Text)
    begin
        Session.LogMessage(
            EventId,
            Message,
            Verbosity::Normal,
            DataClassification::SystemMetadata,
            TelemetryScope::ExtensionPublisher,
            Dim1, Val1,
            Dim2, Val2);
    end;

    local procedure LogWarn(EventId: Text; Message: Text; Dim1: Text; Val1: Text; Dim2: Text; Val2: Text)
    begin
        Session.LogMessage(
            EventId,
            Message,
            Verbosity::Warning,
            DataClassification::SystemMetadata,
            TelemetryScope::ExtensionPublisher,
            Dim1, Val1,
            Dim2, Val2);
    end;

    local procedure LogErr(EventId: Text; Message: Text; Dim1: Text; Val1: Text; Dim2: Text; Val2: Text)
    begin
        Session.LogMessage(
            EventId,
            Message,
            Verbosity::Error,
            DataClassification::SystemMetadata,
            TelemetryScope::ExtensionPublisher,
            Dim1, Val1,
            Dim2, Val2);
    end;


}
// Code related to storage of Client ID and Secret in Isolated Storage
codeunit 50195 "EventGrid Secure Storage"
{
    SingleInstance = true;

// --- Client ID ---
    procedure SetClientId(Value: Text)
    var
        ok: Boolean;
    begin
        ok := IsolatedStorage.Set('EventGridClientId', Value, DataScope::Company );
        if not ok then
            Error('Failed to persist Client ID to Isolated Storage.');
    end;

    procedure GetClientId(): Text
    var
        v: Text;
        ok: Boolean;
    begin
        ok := IsolatedStorage.Get('EventGridClientId', DataScope::Company, v);
        if not ok then
            v := '';
        exit(v);
    end;

    // --- Client Secret ---
    procedure SetClientSecret(Value: Text)
    var
        ok: Boolean;
    begin
        ok := IsolatedStorage.Set('EventGridClientSecret',  Value, DataScope::Company);
        if not ok then
            Error('Failed to persist Client Secret to Isolated Storage.');
    end;

    procedure GetClientSecret(): Text
    var
        v: Text;
        ok: Boolean;
    begin
        ok := IsolatedStorage.Get('EventGridClientSecret', DataScope::Company, v);
        if not ok then
            v := '';
        exit(v);
    end;

    procedure SetEventGridURLDEV(Value: Text)
    var
        ok: Boolean;
    begin
        ok := IsolatedStorage.Set('EventGridURL-DEV', Value, DataScope::Company );
        if not ok then
            Error('Failed to persist EventGridURL-DEV to Isolated Storage.');
    end;

    procedure GetEventGridURLDEV(): Text
    var
        v: Text;
        ok: Boolean;
    begin
        ok := IsolatedStorage.Get('EventGridURL-DEV', DataScope::Company, v);
        if not ok then
            v := '';
        exit(v);
    end;

    procedure SetEventGridURLTEST(Value: Text)
    var
        ok: Boolean;
    begin
        ok := IsolatedStorage.Set('EventGridURL-TEST', Value, DataScope::Company );
        if not ok then
            Error('Failed to persist EventGridURL-TEST to Isolated Storage.');
    end;

    procedure GetEventGridURLTEST(): Text
    var
        v: Text;
        ok: Boolean;
    begin
        ok := IsolatedStorage.Get('EventGridURL-TEST', DataScope::Company, v);
        if not ok then
            v := '';
        exit(v);
    end;
    procedure SetEventGridURLPRE_PROD(Value: Text)
    var
        ok: Boolean;
    begin
        ok := IsolatedStorage.Set('EventGridURL-PRE_PROD', Value, DataScope::Company );
        if not ok then
            Error('Failed to persist EventGridURLPRE_PROD to Isolated Storage.');
    end;
    procedure GetEventGridURLPRE_PROD(): Text
    var
        v: Text;
        ok: Boolean;
    begin
        ok := IsolatedStorage.Get('EventGridURL-PRE_PROD', DataScope::Company, v);
        if not ok then
            v := '';

        exit(v);
    end;

    procedure SetEventGridURLPROD(Value: Text)
    var
        ok: Boolean;
    begin
        ok := IsolatedStorage.Set('EventGridURL-PROD', Value, DataScope::Company );
        if not ok then
            Error('Failed to persist EventGridURL-PROD to Isolated Storage.');
    end;
   
    procedure GetEventGridURLPROD(): Text
    var
        v: Text;
        ok: Boolean;
    begin
        ok := IsolatedStorage.Get('EventGridURL-PROD', DataScope::Company, v);
        if not ok then
            v := '';
        exit(v);
    end;
    procedure SetEventGridTokenURL(Value: Text)
    var
        ok: Boolean;
    begin
        ok := IsolatedStorage.Set('EventGridTokenURL', Value, DataScope::Company );
        if not ok then
            Error('Failed to persist EventGridTokenURL to Isolated Storage.');
    end;

    procedure GetEventGridTokenURL(): Text
    var
        v: Text;
        ok: Boolean;
    begin
        ok := IsolatedStorage.Get('EventGridTokenURL', DataScope::Company, v);
        if not ok then
            v := '';
        exit(v);
    end;
    procedure SetEventGridScope(Value: Text)
    var
        ok: Boolean;
    begin
        ok := IsolatedStorage.Set('EventGridScope', Value, DataScope::Company );
        if not ok then
            Error('Failed to persist EventGridScope to Isolated Storage.');
    end;

    procedure GetEventGridScope(): Text
    var
        v: Text;
        ok: Boolean;
    begin
        ok := IsolatedStorage.Get('EventGridScope', DataScope::Company, v);
        if not ok then
            v := '';
        exit(v);
    end;

    // Optional: cleanup / rotation
    procedure ClearSecrets()
    var
        _ok1: Boolean;
        _ok2: Boolean;
    begin
        _ok1 := IsolatedStorage.Delete('EventGridClientId', DataScope::Company);
        _ok2 := IsolatedStorage.Delete('EventGridClientSecret', DataScope::Company);
        // You could check _ok1/_ok2 if you want to enforce success
    end;

    procedure HasSecrets(): Boolean
    var
        id: Text;
        sec: Text;
        scope: Text;
        tokenURL: Text;
        ok1: Boolean;
        ok2: Boolean;
        ok3: Boolean;
        ok4: Boolean;
    begin
        ok1 := IsolatedStorage.Get('EventGridClientId', DataScope::Company, id);
        ok2 := IsolatedStorage.Get('EventGridClientSecret', DataScope::Company, sec);
        ok3 := IsolatedStorage.Get('EventGridScope', DataScope::Company, scope);
        ok4 := IsolatedStorage.Get('EventGridTokenURL', DataScope::Company, tokenURL);
        exit(ok1 and ok2 and ok3 and ok4 and (id <> '') and (sec <> '') and (scope <> '') and (tokenURL <> ''));
    end;
}

page 50196 "Integration to Azure Setup"
{
    PageType = Card;
    Caption = 'Azure ESB Integration Setup';
    ApplicationArea = All;
    //SourceTable = "EventGrid Setup";
    UsageCategory = Administration;
    AdditionalSearchTerms = 'event grid, azure, oauth, client secret';

    layout
    {
        area(Content)
        {
            group("Client Credentials")
            {
                field(ClientIdTxt; ClientIdTxt)
                {
                    Caption = 'Azure Client ID';
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Storage.SetClientId(ClientIdTxt);
                    end;
                }

                field(ClientSecretTxt; ClientSecretTxt)
                {
                    Caption = 'Azure Client Secret';
                    ApplicationArea = All;
                    ExtendedDatatype = Masked; // 🔐 Hides input

                    trigger OnValidate()
                    begin
                        Storage.SetClientSecret(ClientSecretTxt);
                    end;
                }
            }
            
            group("Azure Settings")
            {
                field("EventGridURLDEVTxt"; "EventGridURLDEVTxt")        
                {
                    Caption = 'EventGrid URL DEV';
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Storage.SetEventGridURLDEV(EventGridURLDEVTxt);
                    end;
                }
                field("EventGridURLTESTTxt"; "EventGridURLTESTTxt")        
                {
                    Caption = 'EventGrid URL TEST';
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Storage.SetEventGridURLTEST(EventGridURLTESTTxt);
                    end;
                }
                field("EventGridURLPREPRODTxt"; "EventGridURLPRE_PRODTxt")        
                {
                    Caption = 'EventGrid URL PRE_PROD';
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Storage.SetEventGridURLPRE_PROD(EventGridURLPRE_PRODTxt);
                    end;
                }
                field("EventGridURLPRODTxt"; "EventGridURLPRODTxt")        
                {
                    Caption = 'EventGrid URL PROD';
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Storage.SetEventGridURLPROD(EventGridURLPRODTxt);
                    end;
                }

                field("EventGridTokenURLTxt"; "EventGridTokenURLTxt")        
                {
                    Caption = 'EventGrid Token URL';
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Storage.SetEventGridTokenURL(EventGridTokenURLTxt);
                    end;
                }
                field("EventGridScopeTxt"; "EventGridScopeTxt")        
                {
                    Caption = 'EventGrid Resource/Scope';
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Storage.SetEventGridScope(EventGridScopeTxt);
                    end;
                } 
            }

        }
    }

    var
        Storage: Codeunit "EventGrid Secure Storage";
        ClientIdTxt: Text;
        ClientSecretTxt: Text;
        EventGridURLDEVTxt: Text;
        EventGridURLTESTTxt: Text;
        EventGridURLPRE_PRODTxt: Text;
        EventGridURLPRODTxt: Text;
        EventGridTokenURLTxt: Text;
        EventGridScopeTxt: Text;

    trigger OnOpenPage()
    begin
        // Prefill from Isolated Storage (won't show secret value)
        ClientIdTxt := Storage.GetClientId();
        ClientSecretTxt := '';
        EventGridURLDEVTxt := Storage.GetEventGridURLDEV();
        EventGridURLTESTTxt := Storage.GetEventGridURLTEST();
        EventGridURLPRODTxt := Storage.GetEventGridURLPROD();
        EventGridURLPRE_PRODTxt := Storage.GetEventGridURLPRE_PROD();
        EventGridTokenURLTxt := Storage.GetEventGridTokenURL();
        EventGridScopeTxt := Storage.GetEventGridScope();
    end;

}






