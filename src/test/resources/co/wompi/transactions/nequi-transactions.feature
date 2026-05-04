Feature: Transacciones Wompi con Nequi

  Background:
    * configure retry = { count: 12, interval: 5000 }

    # Se usa call y no callonce porque Wompi consume el acceptance_token
    # al crear una transacción. Cada escenario debe obtener tokens nuevos.
    * def merchantData = call read('classpath:co/wompi/helpers/get-merchant-tokens.feature')
    * def acceptanceToken = merchantData.acceptanceToken
    * def acceptPersonalAuth = merchantData.acceptPersonalAuth

    * def CryptoUtils = Java.type('co.wompi.utils.CryptoUtils')

    * def buildReference =
      """
      function(prefix){
        return prefix + '-' + java.lang.System.currentTimeMillis();
      }
      """

    * def buildSignature =
      """
      function(reference, amountInCents, currency, integrityKey){
        var raw = '' + reference + amountInCents + currency + integrityKey;
        return CryptoUtils.sha256(raw);
      }
      """

    * def buildNequiRequest =
      """
      function(phoneNumber, reference, signature){
        return {
          acceptance_token: acceptanceToken,
          accept_personal_auth: acceptPersonalAuth,
          amount_in_cents: amountInCents,
          currency: currency,
          signature: signature,
          customer_email: customerEmail,
          reference: reference,
          payment_method: {
            type: 'NEQUI',
            phone_number: phoneNumber
          }
        };
      }
      """

    * def buildFinalStatusRequestHeaders =
      """
      function(){
        return { Authorization: 'Bearer ' + publicKey };
      }
      """

    * def buildCreateTransactionHeaders =
      """
      function(){
        return { Authorization: 'Bearer ' + privateKey };
      }
      """

  @happyPath @nequi
  Scenario Outline: Crear transacción Nequi y validar estado final <expectedStatus>
    * def reference = buildReference('NEQUI')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)
    * def requestBody = buildNequiRequest('<phoneNumber>', reference, signature)

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 201
    And match response.data.id == '#string'
    And match response.data.reference == reference

    * def transactionId = response.data.id

    Given url baseUrl
    And path 'transactions', transactionId
    And headers buildFinalStatusRequestHeaders()
    And retry until response.data.status != 'PENDING'
    When method get
    Then status 200
    And match response.data.status == '<expectedStatus>'

    Examples:
      | phoneNumber | expectedStatus |
      | 3991111111  | APPROVED       |
      | 3992222222  | DECLINED       |
      | 3993333333  | ERROR          |

  @negative @validation
  Scenario: Intentar crear transacción sin acceptance_token
    * def reference = buildReference('NO-ACCEPTANCE')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)

    * def requestBody =
      """
      {
        accept_personal_auth: '#(acceptPersonalAuth)',
        amount_in_cents: #(amountInCents),
        currency: '#(currency)',
        signature: '#(signature)',
        customer_email: '#(customerEmail)',
        reference: '#(reference)',
        payment_method: {
          type: 'NEQUI',
          phone_number: '3991111111'
        }
      }
    """

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 422

  @negative @validation
  Scenario: Intentar crear transacción sin accept_personal_auth
    * def reference = buildReference('NO-PERSONAL-AUTH')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)

    * def requestBody =
      """
      {
        acceptance_token: '#(acceptanceToken)',
        amount_in_cents: #(amountInCents),
        currency: '#(currency)',
        signature: '#(signature)',
        customer_email: '#(customerEmail)',
        reference: '#(reference)',
        payment_method: {
          type: 'NEQUI',
          phone_number: '3991111111'
        }
      }
    """

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 422

  @negative @validation
  Scenario: Intentar crear transacción con firma inválida
    * def reference = buildReference('BAD-SIGNATURE')
    * def invalidSignature = 'firma-invalida-manual'
    * def requestBody = buildNequiRequest('3991111111', reference, invalidSignature)

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 422

  @negative @validation
  Scenario: Intentar crear transacción sin payment_method
    * def reference = buildReference('NO-PAYMENT-METHOD')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)

    * def requestBody =
      """
      {
        acceptance_token: '#(acceptanceToken)',
        accept_personal_auth: '#(acceptPersonalAuth)',
        amount_in_cents: #(amountInCents),
        currency: '#(currency)',
        signature: '#(signature)',
        customer_email: '#(customerEmail)',
        reference: '#(reference)'
      }
    """

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 422

  @negative @validation
  Scenario: Intentar crear transacción con payment_method.type incorrecto
    * def reference = buildReference('BAD-TYPE')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)

    * def requestBody =
      """
      {
        acceptance_token: '#(acceptanceToken)',
        accept_personal_auth: '#(acceptPersonalAuth)',
        amount_in_cents: #(amountInCents),
        currency: '#(currency)',
        signature: '#(signature)',
        customer_email: '#(customerEmail)',
        reference: '#(reference)',
        payment_method: {
          type: 'NEQUIX',
          phone_number: '3991111111'
        }
      }
    """

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 422

  @negative @validation
  Scenario: Intentar crear transacción con phone_number inválido
    * def reference = buildReference('BAD-PHONE')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)
    * def requestBody = buildNequiRequest('123', reference, signature)

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 422

  @negative @validation
  Scenario: Intentar crear transacción con amount_in_cents inválido
    * def reference = buildReference('BAD-AMOUNT')
    * def badAmountInCents = 0
    * def signature = buildSignature(reference, badAmountInCents, currency, integrityKey)

    * def requestBody =
      """
      {
        acceptance_token: '#(acceptanceToken)',
        accept_personal_auth: '#(acceptPersonalAuth)',
        amount_in_cents: #(badAmountInCents),
        currency: '#(currency)',
        signature: '#(signature)',
        customer_email: '#(customerEmail)',
        reference: '#(reference)',
        payment_method: {
          type: 'NEQUI',
          phone_number: '3991111111'
        }
      }
    """

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 422

  @negative @validation
  Scenario: Intentar crear transacción con currency inválida
    * def reference = buildReference('BAD-CURRENCY')
    * def badCurrency = 'USD'
    * def signature = buildSignature(reference, amountInCents, badCurrency, integrityKey)

    * def requestBody =
      """
      {
        acceptance_token: '#(acceptanceToken)',
        accept_personal_auth: '#(acceptPersonalAuth)',
        amount_in_cents: #(amountInCents),
        currency: '#(badCurrency)',
        signature: '#(signature)',
        customer_email: '#(customerEmail)',
        reference: '#(reference)',
        payment_method: {
          type: 'NEQUI',
          phone_number: '3991111111'
        }
      }
    """

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 422

  @negative @duplicate
  Scenario: Intentar crear una segunda transacción con la misma referencia
    * def reference = buildReference('DUPLICATE')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)
    * def requestBody = buildNequiRequest('3991111111', reference, signature)

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request requestBody
    When method post
    Then status 201
    And match response.data.id == '#string'
    And match response.data.reference == reference

    # Se obtienen nuevos tokens porque el primer acceptance_token ya fue usado.
    * def newMerchantData = call read('classpath:co/wompi/helpers/get-merchant-tokens.feature')
    * def acceptanceToken = newMerchantData.acceptanceToken
    * def acceptPersonalAuth = newMerchantData.acceptPersonalAuth

    # Se conserva la misma referencia y la misma firma para provocar duplicidad.
    * def duplicateRequestBody = buildNequiRequest('3991111111', reference, signature)

    Given url baseUrl
    And path 'transactions'
    And headers buildCreateTransactionHeaders()
    And request duplicateRequestBody
    When method post
    Then status 422

  @security @negative
  Scenario: Intentar crear transacción con private key inválida
    * def reference = buildReference('BAD-PRIVATE-KEY')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)
    * def requestBody = buildNequiRequest('3991111111', reference, signature)

    Given url baseUrl
    And path 'transactions'
    And header Authorization = 'Bearer private_key_invalida'
    And request requestBody
    When method post
    Then status 401

  @security @negative
  Scenario: Intentar crear transacción sin Authorization
    * def reference = buildReference('NO-AUTH')
    * def signature = buildSignature(reference, amountInCents, currency, integrityKey)
    * def requestBody = buildNequiRequest('3991111111', reference, signature)

    Given url baseUrl
    And path 'transactions'
    And request requestBody
    When method post
    Then status 401

  @query @negative
  Scenario: Consultar una transacción inexistente
    Given url baseUrl
    And path 'transactions', 'trx_inexistente_123456789'
    And headers buildFinalStatusRequestHeaders()
    When method get
    Then status 404