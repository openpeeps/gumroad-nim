# A Nim client for the Gumroad API - https://gumroad.com/api
#
# (c) 2026 George Lemon | MIT License
#          Made by Humans from OpenPeeps
#          https://github.com/openpeeps/gumroad-nim

import std/[options, strformat, uri]
import ./api

type
  GumroadSubscriptionDuration* = enum
    durationMonthly = "monthly"
    durationQuarterly = "quarterly"
    durationBiannually = "biannually"
    durationAnnually = "annually"
    durationEveryTwoYears = "every_two_years"
  
  GumroadProductBundleProduct* = object
    product_id*: string ## External ID of the included product
    variant_id*: Option[string] ## External ID of the selected variant, if any
    quantity: uint ## Quantity of this item in the bundle
    position: uint ## Order of this item within the bundle

  GumroadCurrency* = enum
    usd,   ## US Dollar
    gbp,   ## British Pound
    eur,   ## Euro
    jpy,   ## Japanese Yen
    inr,   ## Indian Rupee
    aud,   ## Australian Dollar
    cad,   ## Canadian Dollar
    hkd,   ## Hong Kong Dollar
    sgd,   ## Singapore Dollar
    twd,   ## Taiwan Dollar
    nzd,   ## New Zealand Dollar
    brl,   ## Brazilian Real
    zar,   ## South African Rand
    chf,   ## Swiss Franc
    ils,   ## Israeli Shekel
    php,   ## Philippine Peso
    krw,   ## South Korean Won
    pln,   ## Polish Zloty
    czk    ## Czech Koruna

  GumroadProductCover* = object
    id*: string
      ## Unique identifier for the cover
    url*: string
      ## Display URL (retina variant for non-GIF images; original URL for GIFs, videos, and oEmbed covers)
    original_url*: string
      ## URL of the original uploaded asset
    thumbnail*: Option[string]
      ## Thumbnail URL for oEmbed covers; null otherwise
    `type`*: string
      ## One of "image", "video", "oembed", or "unsplash"
    filetype*: Option[string]
      ## File extension; null when no file is attached
    width*: int
      ## Display width in pixels
    height*: int
      ## Display height in pixels
    native_width*: int
      ## Intrinsic width of the source asset in pixels
    native_height*: int
      ## Intrinsic height of the source asset in pixels

  GumroadProduct* = object
    custom_permalink*: Option[string]
      ## Custom URL slug for the product
    custom_receipt*: Option[string]
      ## Custom receipt text
    custom_summary*: Option[string]
      ## Custom summary text
    custom_fields*: Option[seq[string]]
      ## Custom fields for the product
    customizable_price*: Option[bool]
      ## Whether the product has a customizable price (Pay-what-you-want)
    description*: Option[string]
      ## Description of the product
    deleted*: bool
      ## Whether the product has been deleted
    max_purchase_count*: Option[int]
      ## Maximum number of purchases allowed for the product
    name*: string
      ## Name of the product
    preview_url*: Option[string]
      ## URL for previewing the product
    require_shipping*: bool
      ## Whether the product requires shipping
    subscription_duration: Option[GumroadSubscriptionDuration]
      ## Duration of the subscription if the product is a subscription
    published*: bool
      ## Whether the product is published and available for purchase
    id: string
      ## Unique identifier for the product
    price: int
      ## Price of the product in cents (e.g., 1000 for $10.00)
      # purchasing_power_parity_prices: nil
      # Prices for different regions based on purchasing power parity (PPP)
    currency*: GumroadCurrency
      ## Currency code for the product price (e.g., "USD")
    short_url: string
      ## Short URL for the product
    thumbnail_url: string
      ## URL for the product thumbnail image
    covers*: seq[GumroadProductCover]
      ## List of cover images for the product
    main_cover_id*: Option[string]
      ## ID of the main cover image for the product
    tags: seq[string]
      ## List of tags associated with the product
    formatted_price: string
      ## Human-readable formatted price (e.g., "$10.00")
      ## file_info*: 
    bundle_products*: seq[GumroadProductBundleProduct]
      ## List of products included in a bundle (if the product is a bundle)

  GumroadApiResponseProduct* = object
    success*: bool
    products*: seq[GumroadProduct]

proc isEmpty*(res: GumroadApiResponseProduct): bool =
  ## Checks if the API response contains an empty product.
  res.products.len == 0

proc len*(res: GumroadApiResponseProduct): int =
  ## Returns the number of products in the API response.
  res.products.len

proc getProducts*(client: GumroadClient): Future[GumroadApiResponseProduct] {.async.} =
  ## Retrieves a list of products for the authenticated user.
  let res: AsyncResponse = await client.httpGet("products")
  let body = await res.body
  case res.code:
  of Http200:
    result = fromJson(body, GumroadApiResponseProduct)
  else:
    raise newException(GumroadClientError, body)

#
# Product Covers API
#
type
  GumroadProductCoverRequest = object
    url*: string

  GumroadApiResponseProductCovers* = object
    success*: bool
    covers*: seq[GumroadProductCover]
    main_cover_id*: Option[string]

proc postProductCover*(client: GumroadClient,
              productId, url: string): Future[GumroadApiResponseProductCovers] {.async.} =
  ## Adds a cover to a product from a publicly accessible URL.
  if productId.len == 0:
    raise newException(GumroadClientError, "product_id cannot be empty")
  if url.len == 0:
    raise newException(GumroadClientError, "url cannot be empty")

  let payload = GumroadProductCoverRequest(url: url)
  let res: AsyncResponse = await client.httpPost(fmt"products/{productId}/covers", payload)
  let body = await res.body
  case res.code:
  of Http200:
    result = fromJson(body, GumroadApiResponseProductCovers)
  else:
    raise newException(GumroadClientError, body)

proc deleteProductCover*(client: GumroadClient,
      productId, coverId: string): Future[GumroadApiResponseProductCovers] {.async.} =
  ## Deletes a cover from a product.
  if productId.len == 0:
    raise newException(GumroadClientError, "product_id cannot be empty")
  if coverId.len == 0:
    raise newException(GumroadClientError, "cover_id cannot be empty")

  let res: AsyncResponse = await client.httpDelete(fmt"products/{productId}/covers/{coverId}")
  let body = await res.body
  case res.code:
  of Http200:
    result = fromJson(body, GumroadApiResponseProductCovers)
  else:
    raise newException(GumroadClientError, body)

#
# Product Custom fields API
#
type

  GumroadProductCustomField* = object
    name*: string
    required*: string
    variant*: Option[string]

  GumroadProductCustomFieldCreateRequest = object
    name*: string
    required*: bool
    variant*: Option[string]

  GumroadProductCustomFieldUpdateRequest = object
    required*: bool
    variant*: Option[string]
    name*: Option[string]

  GumroadApiResponseProductCustomFields* = object
    success*: bool
    custom_fields*: seq[GumroadProductCustomField]

  GumroadApiResponseProductCustomField* = object
    success*: bool
    custom_field*: GumroadProductCustomField

  GumroadApiResponseDeleteProductCustomField* = object
    success*: bool
    message*: string


proc getProductCustomFields*(
    client: GumroadClient, productId: string
  ): Future[GumroadApiResponseProductCustomFields] {.async.} =
  ## Retrieves all custom fields for a product.
  if productId.len == 0:
    raise newException(GumroadClientError, "product_id cannot be empty")
  let res: AsyncResponse = await client.httpGet(fmt"products/{productId}/custom_fields")
  let body = await res.body
  case res.code:
  of Http200:
    result = fromJson(body, GumroadApiResponseProductCustomFields)
  else:
    raise newException(GumroadClientError, body)

proc postProductCustomField*(
    client: GumroadClient,
    productId, name: string,
    required: bool,
    variant: Option[string] = none(string)
  ): Future[GumroadApiResponseProductCustomField] {.async.} =
  ## Creates a custom field for a product.
  if productId.len == 0:
    raise newException(GumroadClientError, "product_id cannot be empty")
  if name.len == 0:
    raise newException(GumroadClientError, "name cannot be empty")
  let payload = GumroadProductCustomFieldCreateRequest(
    name: name,
    required: required,
    variant: variant
  )

  let res: AsyncResponse = await client.httpPost(fmt"products/{productId}/custom_fields", payload)
  let body = await res.body
  case res.code:
  of Http200:
    result = fromJson(body, GumroadApiResponseProductCustomField)
  else:
    raise newException(GumroadClientError, body)

proc putProductCustomField*(client: GumroadClient, productId, fieldName: string,
        required: bool, variant, name: Option[string] = none(string)
  ): Future[GumroadApiResponseProductCustomField] {.async.} =
  ## Updates an existing custom field.
  if productId.len == 0:
    raise newException(GumroadClientError, "product_id cannot be empty")
  if fieldName.len == 0:
    raise newException(GumroadClientError, "custom_field name cannot be empty")

  let payload = GumroadProductCustomFieldUpdateRequest(
    required: required,
    variant: variant,
    name: name
  )

  let fieldNameEncoded = fieldName.encodeUrl()
  let res: AsyncResponse = await client.httpPut(fmt"products/{productId}/custom_fields/{fieldNameEncoded}", payload)
  let body = await res.body
  case res.code:
  of Http200:
    result = fromJson(body, GumroadApiResponseProductCustomField)
  else:
    raise newException(GumroadClientError, body)

proc deleteProductCustomField*(client: GumroadClient,
        productId, fieldName: string): Future[GumroadApiResponseDeleteProductCustomField] {.async.} =
  ## Permanently deletes a custom field from a product.
  if productId.len == 0:
    raise newException(GumroadClientError, "product_id cannot be empty")
  if fieldName.len == 0:
    raise newException(GumroadClientError, "custom_field name cannot be empty")
  let fieldNameEncoded = fieldName.encodeUrl()
  let res: AsyncResponse = await client.httpDelete(fmt"products/{productId}/custom_fields/{fieldNameEncoded}")
  let body = await res.body
  case res.code:
  of Http200:
    result = fromJson(body, GumroadApiResponseDeleteProductCustomField)
  else:
    raise newException(GumroadClientError, body)