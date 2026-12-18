# eCourier Ruby SDK

Send and receive electronic documents over Peppol and NemHandel. Manage companies and their participant registrations, look up which document types an address can receive, and verify webhook deliveries.

## Install and connect

Use Ruby 3.3 or later. Run `gem install ecourier` or add `gem 'ecourier'` to your Gemfile and run `bundle install`.

```ruby
require 'ecourier'

client = Ecourier::Client.new(ENV.fetch('ECOURIER_API_KEY'))
client.companies.list.items.take(5).each { |company| puts company.name }
```

Your [workspace and API key](https://docs.ecourier.io/documentation/getting-started/introduction) select the team and test or live mode. Use a test key while developing. Test mode still transmits documents on test networks. Use your own registered addresses and IDs in the examples below. Run write operations individually when you intend to change data.

You can share one client across threads. Read each stream from one thread at a time. Overlapping calls can open separate connections. As calls finish, the client keeps up to one idle connection for reuse and closes the rest. There is no client close step.

```ruby
client = Ecourier::Client.new(
  ENV.fetch('ECOURIER_API_KEY'),
  base_url: 'https://api.ecourier.io/v1',
  connect_timeout: 10,
  request_timeout: 100
)
```

These defaults are in seconds. Use a full API root including the version. HTTP without TLS is limited to loopback for local testing. The request deadline covers buffered replies. Downloads have a deadline for headers and a timeout for each idle wait, so a transfer can run longer while data keeps arriving.

## Companies

A company is the legal entity behind one or more participant addresses. Use the eCourier ID for subsequent changes.

```ruby
companies = client.companies
matches = companies.list(channel: Ecourier::Channel::PEPPOL, country: ['DK', 'SE'], signed: true)
matches.each { |company| puts [company.company_no, company.name].join(' ') }

company_id = ENV.fetch('COMPANY_ID')
company = companies.find(company_id)
puts company.web_url
response = companies.get(company_id)
puts response.code
```

For standard signing, send the signer to the returned URL. Wait for signing to complete before adding participants. Teams using an intermediary agreement can register participants right away.

```ruby
signer = Ecourier::CompanyAuthorisationSignerData.new(first_name: 'Liv', last_name: 'Holm', title: 'Director')
registration = Ecourier::CreateCompanyData.new(
  name: 'Harbour Books ApS', country: 'DK', company_no: '12345678', signer: signer,
  redirect_url: 'https://example.org/complete'
)
created = companies.create(registration)
puts created.authorisation&.sign_url
renamed = companies.update(created.id, Ecourier::UpdateCompanyData.new(name: 'Harbour Press ApS'))
```

With a Custom Signing Agreement, create the company without a signer and upload the signed PDF separately. The file may be up to 1 MB. This records signing while staff review is pending. An existing agreement cannot be replaced here.

```ruby
upload = Ecourier::SubmitAuthorisationPdfData.new(pdf: File.binread('agreement.pdf'), signer: signer)
companies.submit_authorisation_pdf(company_id, upload)
```

Soft-deletion covers child companies too. First remove participants throughout the tree.

```ruby
companies.delete(company_id)
```

## Documents

Filter the list by `type`, `ubl_id` or `ubl_uuid`. Each accepts multiple values.
Spaces, commas and leading zeroes are part of an identifier. Each list item exposes
`ubl.id` and `ubl.uuid` when available. The creation window includes `created_from`
and excludes `created_to`. Use `Time` values for both bounds.
The SDK converts the bounds to UTC. The API accepts up to six fractional digits.

For JSON and XML sends, set `idempotency_key` to identify one submission.
If the outcome is uncertain, repeat the same request with the same key in the same team
and mode before expiry to get the original document ID. A different request with that
key returns HTTP 422 (`Api.IdempotencyConflict`). Quote keys containing commas.
The SDK rejects leading or trailing spaces and tabs. Spaces inside quotes are preserved.
The default lifetime is 24 hours. Set `idempotency_key_ttl` in seconds (86400 to 2592000).
The SDK does not retry automatically. A send without a key or after expiry can create a duplicate.

### Send an invoice as JSON

Use `Date` for calendar dates. Supply amounts, rates and quantities as decimal strings, including trailing zeros. For a BigDecimal use `amount.to_s('F')`. eCourier converts the invoice to the XML format for the channel.

```ruby
address = Ecourier::SimplifiedAddressData.new(
  street_name: 'Harbour 10', city: 'Aarhus', postal_code: '8000', country: 'DK'
)
seller = Ecourier::InvoicePartyData.new(
  participant: Ecourier::ParticipantIdentifier.new(scheme: 'DK:CVR', id: ENV.fetch('SELLER_CVR')),
  name: 'Harbour Press ApS', simplified_address: address
)
buyer = Ecourier::InvoicePartyData.new(
  participant: Ecourier::ParticipantIdentifier.new(scheme: 'GLN', id: ENV.fetch('BUYER_GLN')),
  name: 'Market Books', simplified_address: address.with(street_name: 'Market 4')
)
line = Ecourier::InvoiceLineData.new(
  id: '1', name: 'Bookbinding', quantity: '2', unit_price: '50.00', line_total: '100.00',
  tax_category: Ecourier::InvoiceTaxCategoryData.new(code: 'S', percent: '25', tax_amount: '25.00')
)
invoice = Ecourier::InvoiceDocumentData.new(
  type: Ecourier::InvoiceDocumentType::INVOICE, id: 'HB-487', issue_date: Date.today,
  due_date: Date.today + 30, currency: Ecourier::Currency::DKK, supplier: seller, customer: buyer,
  lines: [line], payment: Ecourier::InvoicePaymentData.new(payment_terms_note: 'Due in 30 days'),
  totals: Ecourier::InvoiceTotalsData.new(subtotal_amount: '100.00', tax_amount: '25.00', total_amount: '125.00')
)
documents = client.documents
receipt = documents.send_json(Ecourier::Channel::PEPPOL, invoice)
puts receipt.id
```

If you supply line tax, include it on every line. For a credit note, use the earlier invoice number in a billing reference.

```ruby
credit = invoice.with(
  type: Ecourier::InvoiceDocumentType::CREDIT_NOTE, id: 'CN-488',
  invoice_document_references: [Ecourier::InvoiceDocumentReferenceData.new(id: invoice.id)]
)
```

### Submit native XML

Use the schema required by the network. The API accepts XML before validation and delivery finish. Track the returned ID using webhooks or document details. Submitting the same UUID twice can deliver two documents. The SDK never retries a submission.

```ruby
receipt = documents.send_xml(
  File.binread('invoice.xml'), Ecourier::Channel::PEPPOL,
  Ecourier::IdentifierScheme::DK_CVR, ENV.fetch('SELLER_CVR'),
  Ecourier::IdentifierScheme::GLN, ENV.fetch('BUYER_GLN')
)
document = documents.find(receipt.id)
puts document.status
document.validation.errors.each { |issue| warn issue.code }
raw = documents.get(receipt.id)
puts raw['Content-Type']
```

### Receive and render

XML, PDF and HTML downloads yield binary chunks to a required block and return `nil` on completion. Omitting the block raises `ArgumentError` before any request. The SDK releases the stream even if the block raises.

Experimental PDF and HTML rendering is available for invoices and credit notes except XRechnung Extension. Labels default to English.

Collect the IDs before acknowledging any documents. Each acknowledgement removes a document from the Ready list, which can move the next document onto a page you've already read.

```ruby
incoming = documents.list(direction: Ecourier::Direction::RECEIVE, status: Ecourier::DocumentStatus::READY)
ready_ids = incoming.map(&:id)
ready_ids.each do |document_id|
  File.open("#{document_id}.xml", 'wb') do |output|
    documents.content_as_xml(document_id) { |bytes| output.write(bytes) }
  end
  documents.mark_delivered(document_id)
end

id = ENV.fetch('DOCUMENT_ID')
File.open('copy.pdf', 'wb') do |output|
  documents.render_as_pdf(id, locale: Ecourier::Locale::DA) { |bytes| output.write(bytes) }
end
File.open('copy.html', 'wb') do |output|
  documents.render_as_html(id) { |bytes| output.write(bytes) }
end
```

Acknowledge only after successful processing. To move a received document back to Ready, call `documents.mark_delivered(id, delivered: false)`.

## Participants

Register a network address for an authorised company. Registration is asynchronous. Check channel activation in the portal. For a GLN, omit the identifier to request assignment or supply one you own.

```ruby
participants = client.participants
participants.list(company_id: company_id, scheme: 'GLN').each { |item| puts item.full_identifier }
participant = participants.create(Ecourier::CreateParticipantData.new(
  company_id: company_id, scheme: 'GLN', channels: [Ecourier::Channel::PEPPOL]
))
current = participants.find(participant.id)
puts current.web_url
raw = participants.get(participant.id)
puts raw.code
```

Omit a keyword to leave a field unchanged. For nullable fields, `Ecourier::UNDEFINED` means omitted and `nil` sends JSON null. This example resets the capability set to the default and preserves the channels. A supplied channel list replaces the old list.

```ruby
changes = Ecourier::UpdateParticipantData.new(capability_set_id: nil)
participants.update(participant.id, changes)
```

To remove a registration, use its eCourier ID.

```ruby
participants.delete(participant.id)
```

## Lookup

Look up what a company can receive by network, identifier scheme and address. The directory can list receiving capabilities without a business card. In that case the name and other card fields can be nil.

```ruby
address = [Ecourier::Channel::PEPPOL, Ecourier::IdentifierScheme::GLN, ENV.fetch('BUYER_GLN')]
entry = client.lookup.find_participant(*address)
entry.document_types.each do |kind|
  puts kind.name || kind.id
  kind.profiles.select(&:supported).each { |profile| puts profile.name || profile.id }
end
raw = client.lookup.get(*address)
puts raw.code
```

## Pagination and values

List calls return an `Ecourier::Paginator` without fetching a page. Supply one value or an array for a repeated filter. Iterate directly or use `items` to fetch more only as needed. A page number starts at 1. The default page size is 25, with a range of 1 to 100.

```ruby
history = client.documents.list(status: ['Ready', 'Delivered'], per_page: 50)
history.each { |item| puts item.id }
recent = history.items.take(10)
page = history.page(2)
puts [page.current_page, page.last_page, page.per_page, page.total].join(' ')
page.items.each { |item| puts item.created_at.getutc }
```

Models are immutable Ruby data objects. Use `with` to make a changed copy. Response arrays are frozen. Timestamps are `Time` values. Identifiers, URLs and enum fields are strings. An unfamiliar enum value stays exactly as received. Use a resource's `get` method to see extra fields in the original `Net::HTTPResponse`.

## Webhooks

**Verify before parsing.** Pass the exact request bytes and the Signature header, which may be nil. Deliveries are retried. Deduplicate by `event_id` using a durable unique key. Store or enqueue the event atomically with that key and respond quickly with 2xx, including for duplicates. Process long-running work afterward.

```ruby
# In a Rack handler, store_once is the application's durable enqueue operation.
def receive(env, store_once)
  bytes = env.fetch('rack.input').read
  signature = env['HTTP_SIGNATURE']
  secret = ENV.fetch('ECOURIER_WEBHOOK_SECRET')
  return [401, {}, []] unless Ecourier::WebhookSignature.verify(bytes, signature, secret)

  event = Ecourier::WebhookEventFactory.from_request_body(bytes)
  store_once.call(event.event_id, event)
  [204, {}, []]
rescue ArgumentError
  [400, {}, []]
end
```

Both event classes include `Ecourier::WebhookEvent`. A `DocumentWebhook` has a `document` snapshot. Older events may have nil fields even where a REST response requires a value. Missing lists are frozen empty arrays. An `UnknownWebhook` has `event == Ecourier::WebhookEventType::UNKNOWN`, the original `event_name` and a deeply frozen JSON `payload`. See the [webhook reference](https://docs.ecourier.io/api-reference/webhooks).

## Errors

All HTTP failures inherit from `Ecourier::Error`. Read `status`, `message`, `error_code` (nil when absent) and `response`. The original bytes remain available from `response.body`. Keep response bodies and server messages out of logs because they can contain sensitive data.

| HTTP | Error in Ecourier |
| --- | --- |
| 400 | BadRequestError |
| 401 | AuthenticationError |
| 402 | PaymentRequiredError |
| 403 | ForbiddenError |
| 404 | NotFoundError |
| 410 | GoneError |
| 422 | ValidationError |
| 424 | FailedDependencyError |
| 429 | RateLimitExceededError |
| Other failures, including redirects | Error |

```ruby
begin
  client.companies.create(registration)
rescue Ecourier::ValidationError => error
  field_messages = error.errors.fetch('company_no', [])
rescue Ecourier::RateLimitExceededError => error
  wait_seconds = error.retry_after
  window = [error.limit, error.remaining, error.resets_at]
rescue Ecourier::Error => error
  failure = [error.status, error.error_code]
end
```

Rate headers may be absent. Use `retry_after` in seconds or the `resets_at` time to schedule a later attempt. The SDK neither sleeps nor follows redirects.

- `Ecourier::NetworkError` retains the transport failure in `cause`. A timeout can leave submission uncertain. Check delivery before resending.
- `Ecourier::UnexpectedResponseError` retains a successful response that could not be decoded. Its subclasses `MissingResponseFieldError` and `InvalidResponseFieldError` identify the `data_class` and wire `field`.
- `ArgumentError` indicates an unusable argument or an unreadable webhook. The API validates business rules.

## Additional requests

For an endpoint in the [REST reference](https://docs.ecourier.io/api-reference/v1) without a dedicated method, use a relative path. The same authentication, timeouts and errors apply.

```ruby
response = client.request('GET', '/companies', query: { 'filter[country][]' => ['DK', 'SE'] })
puts response.code
```

Supply string headers with `headers:`. Use `json:` for JSON values with string keys or `body:` for raw bytes. Omit both for no body. Passing `json: nil` sends null.

See [Contributing](CONTRIBUTING.md) for local tests and [Security](SECURITY.md) for private reporting. Released under the [MIT license](LICENSE).
