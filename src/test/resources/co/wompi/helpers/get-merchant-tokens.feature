Feature: Obtener tokens de aceptación del comercio

  Scenario: Consultar merchant y extraer tokens
    Given url baseUrl
    And path 'merchants', publicKey
    When method get
    Then status 200

    * def acceptanceToken = response.data.presigned_acceptance.acceptance_token
    * def acceptPersonalAuth = response.data.presigned_personal_data_auth.acceptance_token

    * match acceptanceToken == '#string'
    * match acceptPersonalAuth == '#string'