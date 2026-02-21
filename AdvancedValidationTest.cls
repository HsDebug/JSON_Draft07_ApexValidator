/**
 * Advanced test suite for complex validation scenarios
 * Tests composition keywords (allOf, anyOf, oneOf) and conditional logic
 */
@isTest
public class AdvancedValidationTest {
    
    /**
     * Test anyOf validation - at least one schema must match
     */
    @isTest
    static void testAnyOfValidation() {
        String schemaJson = '{' +
            '"anyOf": [' +
            '  { "type": "string" },' +
            '  { "type": "integer" }' +
            ']' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid with string
        ValidationResult result1 = orchestrator.validatePayload('test');
        System.assert(result1.isValid, 'String should match anyOf');
        
        // Valid with integer
        ValidationResult result2 = orchestrator.validatePayload(42);
        System.assert(result2.isValid, 'Integer should match anyOf');
        
        // Invalid with boolean
        ValidationResult result3 = orchestrator.validatePayload(true);
        System.assertEquals(false, result3.isValid, 'Boolean should not match anyOf');
    }
    
    /**
     * Test oneOf validation - exactly one schema must match
     */
    @isTest
    static void testOneOfValidation() {
        String schemaJson = '{' +
            '"oneOf": [' +
            '  { "type": "object", "properties": { "type": { "const": "string" } }, "required": ["type"] },' +
            '  { "type": "object", "properties": { "type": { "const": "number" } }, "required": ["type"] },' +
            '  { "type": "object", "properties": { "type": { "const": "boolean" } }, "required": ["type"] }' +
            ']' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid - matches exactly one schema
        Map<String, Object> payload = new Map<String, Object>();
        payload.put('type', 'string');
        
        ValidationResult result = orchestrator.validatePayload(payload);
        System.assert(result.isValid, 'Should match exactly one oneOf schema');
    }
    
    /**
     * Test allOf validation - all schemas must match
     */
    @isTest
    static void testAllOfValidation() {
        String schemaJson = '{' +
            '"allOf": [' +
            '  { "type": "object", "properties": { "name": { "type": "string" } }, "required": ["name"] },' +
            '  { "type": "object", "properties": { "age": { "type": "integer" } }, "required": ["age"] }' +
            ']' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid - satisfies all schemas
        Map<String, Object> valid = new Map<String, Object>();
        valid.put('name', 'John');
        valid.put('age', 30);
        
        ValidationResult result1 = orchestrator.validatePayload(valid);
        System.assert(result1.isValid, 'Should satisfy all allOf schemas');
        
        // Invalid - missing required field from one schema
        Map<String, Object> invalid = new Map<String, Object>();
        invalid.put('name', 'John');
        
        ValidationResult result2 = orchestrator.validatePayload(invalid);
        System.assertEquals(false, result2.isValid, 'Should fail if any allOf schema fails');
    }
    
    /**
     * Test complex conditional validation
     */
    @isTest
    static void testConditionalValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "userType": { "type": "string", "enum": ["personal", "business"] },' +
            '  "personalName": { "type": "string" },' +
            '  "businessName": { "type": "string" }' +
            '},' +
            '"if": { "properties": { "userType": { "const": "business" } } },' +
            '"then": { "required": ["businessName"] },' +
            '"else": { "required": ["personalName"] }' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Business type - should require businessName
        Map<String, Object> business = new Map<String, Object>();
        business.put('userType', 'business');
        business.put('businessName', 'Acme Corp');
        
        ValidationResult result1 = orchestrator.validatePayload(business);
        System.assert(result1.isValid, 'Business type should have businessName');
        
        // Personal type - should require personalName
        Map<String, Object> personal = new Map<String, Object>();
        personal.put('userType', 'personal');
        personal.put('personalName', 'John Doe');
        
        ValidationResult result2 = orchestrator.validatePayload(personal);
        System.assert(result2.isValid, 'Personal type should have personalName');
    }
    
    /**
     * Test unique items validation
     */
    @isTest
    static void testUniqueItemsValidation() {
        String schemaJson = '{' +
            '"type": "array",' +
            '"items": { "type": "string" },' +
            '"uniqueItems": true' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid - all unique
        List<Object> unique = new List<Object>();
        unique.add('item1');
        unique.add('item2');
        unique.add('item3');
        
        ValidationResult result1 = orchestrator.validatePayload(unique);
        System.assert(result1.isValid, 'All unique items should pass');
        
        // Invalid - duplicates
        List<Object> duplicates = new List<Object>();
        duplicates.add('item1');
        duplicates.add('item1');
        duplicates.add('item2');
        
        ValidationResult result2 = orchestrator.validatePayload(duplicates);
        System.assertEquals(false, result2.isValid, 'Duplicate items should fail');
    }
    
    /**
     * Test format validation
     */
    @isTest
    static void testFormatValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "email": { "type": "string", "format": "email" },' +
            '  "website": { "type": "string", "format": "uri" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid
        Map<String, Object> valid = new Map<String, Object>();
        valid.put('email', 'user@example.com');
        valid.put('website', 'https://example.com');
        
        ValidationResult result1 = orchestrator.validatePayload(valid);
        System.assert(result1.isValid, 'Valid formats should pass');
        
        // Invalid email
        Map<String, Object> invalidEmail = new Map<String, Object>();
        invalidEmail.put('email', 'not-an-email');
        invalidEmail.put('website', 'https://example.com');
        
        ValidationResult result2 = orchestrator.validatePayload(invalidEmail);
        System.assertEquals(false, result2.isValid, 'Invalid email format should fail');
    }
    
    /**
     * Test const validation
     */
    @isTest
    static void testConstValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "version": { "type": "string", "const": "1.0" },' +
            '  "schemaVersion": { "type": "string", "const": "2.0" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid
        Map<String, Object> valid = new Map<String, Object>();
        valid.put('version', '1.0');
        valid.put('schemaVersion', '2.0');
        
        ValidationResult result1 = orchestrator.validatePayload(valid);
        System.assert(result1.isValid, 'Correct const values should pass');
        
        // Invalid
        Map<String, Object> invalid = new Map<String, Object>();
        invalid.put('version', '2.0');
        invalid.put('schemaVersion', '2.0');
        
        ValidationResult result2 = orchestrator.validatePayload(invalid);
        System.assertEquals(false, result2.isValid, 'Wrong const value should fail');
    }
    
    /**
     * Test nested object validation
     */
    @isTest
    static void testNestedObjectValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "address": {' +
            '    "type": "object",' +
            '    "properties": {' +
            '      "street": { "type": "string" },' +
            '      "city": { "type": "string" },' +
            '      "zipcode": { "type": "string", "pattern": "^\\\\d{5}$" }' +
            '    },' +
            '    "required": ["street", "city"]' +
            '  }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid
        Map<String, Object> valid = new Map<String, Object>();
        Map<String, Object> address = new Map<String, Object>();
        address.put('street', '123 Main St');
        address.put('city', 'Springfield');
        address.put('zipcode', '12345');
        valid.put('address', address);
        
        ValidationResult result1 = orchestrator.validatePayload(valid);
        System.assert(result1.isValid, 'Valid nested object should pass');
        
        // Invalid - missing required
        Map<String, Object> invalid = new Map<String, Object>();
        Map<String, Object> badAddress = new Map<String, Object>();
        badAddress.put('street', '123 Main St');
        invalid.put('address', badAddress);
        
        ValidationResult result2 = orchestrator.validatePayload(invalid);
        System.assertEquals(false, result2.isValid, 'Missing required nested field should fail');
        
        // Invalid - bad pattern
        Map<String, Object> badZip = new Map<String, Object>();
        Map<String, Object> zipAddress = new Map<String, Object>();
        zipAddress.put('street', '123 Main St');
        zipAddress.put('city', 'Springfield');
        zipAddress.put('zipcode', 'ABCDE');
        badZip.put('address', zipAddress);
        
        ValidationResult result3 = orchestrator.validatePayload(badZip);
        System.assertEquals(false, result3.isValid, 'Invalid zipcode pattern should fail');
    }
    
    /**
     * Test additional properties validation
     */
    @isTest
    static void testAdditionalPropertiesValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string" }' +
            '},' +
            '"additionalProperties": false' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid - only defined properties
        Map<String, Object> valid = new Map<String, Object>();
        valid.put('name', 'John');
        
        ValidationResult result1 = orchestrator.validatePayload(valid);
        System.assert(result1.isValid, 'Only defined properties should pass');
        
        // Invalid - has additional property
        Map<String, Object> invalid = new Map<String, Object>();
        invalid.put('name', 'John');
        invalid.put('age', 30);
        
        ValidationResult result2 = orchestrator.validatePayload(invalid);
        System.assertEquals(false, result2.isValid, 'Additional property should fail when not allowed');
    }
    
    /**
     * Test array of objects validation
     */
    @isTest
    static void testArrayOfObjectsValidation() {
        String schemaJson = '{' +
            '"type": "array",' +
            '"items": {' +
            '  "type": "object",' +
            '  "properties": {' +
            '    "id": { "type": "integer" },' +
            '    "name": { "type": "string" }' +
            '  },' +
            '  "required": ["id", "name"]' +
            '},' +
            '"minItems": 1' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid
        List<Object> valid = new List<Object>();
        Map<String, Object> item1 = new Map<String, Object>();
        item1.put('id', 1);
        item1.put('name', 'Item 1');
        valid.add(item1);
        
        Map<String, Object> item2 = new Map<String, Object>();
        item2.put('id', 2);
        item2.put('name', 'Item 2');
        valid.add(item2);
        
        ValidationResult result1 = orchestrator.validatePayload(valid);
        System.assert(result1.isValid, 'Valid array of objects should pass');
        
        // Invalid - missing required field in object
        List<Object> invalid = new List<Object>();
        Map<String, Object> badItem = new Map<String, Object>();
        badItem.put('id', 1);
        invalid.add(badItem);
        
        ValidationResult result2 = orchestrator.validatePayload(invalid);
        System.assertEquals(false, result2.isValid, 'Missing required field should fail');
    }
    
    /**
     * Test validator with validation JSON string
     */
    @isTest
    static void testValidateJsonString() {
        String schemaJson = '{ "type": "object", "properties": { "name": { "type": "string" } } }';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        String validJson = '{ "name": "John" }';
        ValidationResult result1 = orchestrator.validateJsonString(validJson);
        System.assert(result1.isValid, 'Valid JSON string should pass');
        
        String invalidJson = '{ invalid json }';
        ValidationResult result2 = orchestrator.validateJsonString(invalidJson);
        System.assertEquals(false, result2.isValid, 'Invalid JSON should fail');
    }
}
