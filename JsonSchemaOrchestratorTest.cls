/**
 * Comprehensive test suite for JSON Schema Parser and Validator
 * Tests all three main components: Parser, Validator, and Generator
 */
@isTest
public class JsonSchemaOrchestratorTest {
    
    /**
     * Test basic schema parsing
     */
    @isTest
    static void testBasicSchemaParsing() {
        String schemaJson = '{ "type": "object", "properties": { "name": { "type": "string" } }, "required": ["name"] }';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        System.assertNotNull(schema, 'Schema should be parsed');
        System.assertEquals('object', schema.nodeType, 'Root type should be object');
        System.assert(schema.properties.containsKey('name'), 'Should have name property');
        System.assert(schema.requiredProperties.contains('name'), 'name should be required');
    }
    
    /**
     * Test complex schema with nested objects
     */
    @isTest
    static void testNestedObjectParsing() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "user": {' +
            '    "type": "object",' +
            '    "properties": {' +
            '      "name": { "type": "string" },' +
            '      "age": { "type": "integer" }' +
            '    }' +
            '  }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        System.assertNotNull(schema.properties.get('user'), 'Should have user property');
        SchemaNodeModel userNode = schema.properties.get('user');
        System.assertEquals('object', userNode.nodeType, 'user should be object');
        System.assert(userNode.properties.containsKey('name'), 'user should have name');
        System.assert(userNode.properties.containsKey('age'), 'user should have age');
    }
    
    /**
     * Test array schema parsing
     */
    @isTest
    static void testArraySchemaParsing() {
        String schemaJson = '{' +
            '"type": "array",' +
            '"items": { "type": "string" },' +
            '"minItems": 1,' +
            '"maxItems": 10' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        System.assertEquals('array', schema.nodeType, 'Root should be array');
        System.assertNotNull(schema.itemSchema, 'Should have item schema');
        System.assertEquals('string', schema.itemSchema.nodeType, 'Items should be string');
        System.assertEquals(1, schema.minItems, 'minItems should be 1');
        System.assertEquals(10, schema.maxItems, 'maxItems should be 10');
    }
    
    /**
     * Test enum and const parsing
     */
    @isTest
    static void testEnumAndConstParsing() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "status": { "type": "string", "enum": ["active", "inactive", "pending"] },' +
            '  "version": { "type": "string", "const": "1.0" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        SchemaNodeModel statusNode = schema.properties.get('status');
        System.assertEquals(3, statusNode.enumValues.size(), 'Should have 3 enum values');
        System.assert(statusNode.enumValues.contains('active'), 'Should contain active');
        
        SchemaNodeModel versionNode = schema.properties.get('version');
        System.assertNotNull(versionNode.constValue, 'Should have const value');
        System.assertEquals('1.0', versionNode.constValue, 'const should be 1.0');
    }
    
    /**
     * Test allOf composition parsing
     */
    @isTest
    static void testAllOfParsing() {
        String schemaJson = '{' +
            '"allOf": [' +
            '  { "type": "object", "properties": { "name": { "type": "string" } } },' +
            '  { "properties": { "age": { "type": "integer" } } }' +
            ']' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        System.assertEquals(2, schema.allOfSchemas.size(), 'Should have 2 allOf schemas');
    }
    
    /**
     * Test oneOf composition parsing
     */
    @isTest
    static void testOneOfParsing() {
        String schemaJson = '{' +
            '"oneOf": [' +
            '  { "type": "string" },' +
            '  { "type": "integer" },' +
            '  { "type": "boolean" }' +
            ']' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        System.assertEquals(3, schema.oneOfSchemas.size(), 'Should have 3 oneOf schemas');
    }
    
    /**
     * Test conditional validation parsing
     */
    @isTest
    static void testConditionalParsing() {
        String schemaJson = '{' +
            '"if": { "properties": { "type": { "const": "business" } } },' +
            '"then": { "properties": { "businessName": { "type": "string" } }, "required": ["businessName"] },' +
            '"else": { "properties": { "firstName": { "type": "string" } }, "required": ["firstName"] }' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        System.assertNotNull(schema.ifCondition, 'Should have if condition');
        System.assertNotNull(schema.thenSchema, 'Should have then schema');
        System.assertNotNull(schema.elseSchema, 'Should have else schema');
    }
    
    /**
     * Test basic payload validation - valid payload
     */
    @isTest
    static void testValidPayload() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string" },' +
            '  "age": { "type": "integer" }' +
            '},' +
            '"required": ["name"]' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        Map<String, Object> payload = new Map<String, Object>();
        payload.put('name', 'John');
        payload.put('age', 30);
        
        ValidationResult result = orchestrator.validatePayload(payload);
        
        System.assert(result.isValid, 'Payload should be valid');
        System.assertEquals(0, result.getErrorCount(), 'Should have no errors');
    }
    
    /**
     * Test payload validation - invalid type
     */
    @isTest
    static void testInvalidTypeValidation() {
        String schemaJson = '{ "type": "object", "properties": { "name": { "type": "string" }, "age": { "type": "integer" } } }';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        Map<String, Object> payload = new Map<String, Object>();
        payload.put('name', 'John');
        payload.put('age', 'thirty');
        
        ValidationResult result = orchestrator.validatePayload(payload);
        
        System.assertEquals(false, result.isValid, 'Payload should be invalid');
        System.assert(result.getErrorCount() > 0, 'Should have errors');
    }
    
    /**
     * Test payload validation - missing required
     */
    @isTest
    static void testMissingRequiredValidation() {
        String schemaJson = '{ "type": "object", "properties": { "name": { "type": "string" } }, "required": ["name"] }';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        Map<String, Object> payload = new Map<String, Object>();
        
        ValidationResult result = orchestrator.validatePayload(payload);
        
        System.assertEquals(false, result.isValid, 'Payload should be invalid');
        System.assert(result.getErrorCount() > 0, 'Should have errors');
    }
    
    /**
     * Test string pattern validation
     */
    @isTest
    static void testStringPatternValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "systemId": { "type": "string", "pattern": "^SYS-[A-Z0-9]{8}$" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid
        Map<String, Object> validPayload = new Map<String, Object>();
        validPayload.put('systemId', 'SYS-A1B2C3D4');
        
        ValidationResult validResult = orchestrator.validatePayload(validPayload);
        System.assert(validResult.isValid, 'Valid pattern should pass');
        
        // Invalid
        Map<String, Object> invalidPayload = new Map<String, Object>();
        invalidPayload.put('systemId', 'INVALID-XYZ');
        
        ValidationResult invalidResult = orchestrator.validatePayload(invalidPayload);
        System.assertEquals(false, invalidResult.isValid, 'Invalid pattern should fail');
    }
    
    /**
     * Test string length constraints
     */
    @isTest
    static void testStringLengthValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string", "minLength": 3, "maxLength": 50 }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Too short
        Map<String, Object> tooShort = new Map<String, Object>();
        tooShort.put('name', 'ab');
        
        ValidationResult result1 = orchestrator.validatePayload(tooShort);
        System.assertEquals(false, result1.isValid, 'Should fail minLength');
        
        // Too long
        Map<String, Object> tooLong = new Map<String, Object>();
        tooLong.put('name', 'a'.repeat(51));
        
        ValidationResult result2 = orchestrator.validatePayload(tooLong);
        System.assertEquals(false, result2.isValid, 'Should fail maxLength');
        
        // Valid
        Map<String, Object> valid = new Map<String, Object>();
        valid.put('name', 'John');
        
        ValidationResult result3 = orchestrator.validatePayload(valid);
        System.assert(result3.isValid, 'Should pass length constraints');
    }
    
    /**
     * Test number constraints
     */
    @isTest
    static void testNumberConstraintValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "score": { "type": "number", "minimum": 0, "maximum": 100 }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Too small
        Map<String, Object> tooSmall = new Map<String, Object>();
        tooSmall.put('score', -5);
        
        ValidationResult result1 = orchestrator.validatePayload(tooSmall);
        System.assertEquals(false, result1.isValid, 'Should fail minimum');
        
        // Too large
        Map<String, Object> tooLarge = new Map<String, Object>();
        tooLarge.put('score', 105);
        
        ValidationResult result2 = orchestrator.validatePayload(tooLarge);
        System.assertEquals(false, result2.isValid, 'Should fail maximum');
        
        // Valid
        Map<String, Object> valid = new Map<String, Object>();
        valid.put('score', 75);
        
        ValidationResult result3 = orchestrator.validatePayload(valid);
        System.assert(result3.isValid, 'Should pass number constraints');
    }
    
    /**
     * Test enum validation
     */
    @isTest
    static void testEnumValidation() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "status": { "type": "string", "enum": ["active", "inactive", "pending"] }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Valid
        Map<String, Object> valid = new Map<String, Object>();
        valid.put('status', 'active');
        
        ValidationResult result1 = orchestrator.validatePayload(valid);
        System.assert(result1.isValid, 'Valid enum should pass');
        
        // Invalid
        Map<String, Object> invalid = new Map<String, Object>();
        invalid.put('status', 'unknown');
        
        ValidationResult result2 = orchestrator.validatePayload(invalid);
        System.assertEquals(false, result2.isValid, 'Invalid enum should fail');
    }
    
    /**
     * Test array validation
     */
    @isTest
    static void testArrayValidation() {
        String schemaJson = '{' +
            '"type": "array",' +
            '"items": { "type": "string" },' +
            '"minItems": 1,' +
            '"maxItems": 5' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        // Too few items
        List<Object> tooFew = new List<Object>();
        
        ValidationResult result1 = orchestrator.validatePayload(tooFew);
        System.assertEquals(false, result1.isValid, 'Should fail minItems');
        
        // Valid
        List<Object> valid = new List<Object>();
        valid.add('item1');
        valid.add('item2');
        
        ValidationResult result2 = orchestrator.validatePayload(valid);
        System.assert(result2.isValid, 'Should pass array constraints');
    }
    
    /**
     * Test sample data generation
     */
    @isTest
    static void testSampleDataGeneration() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string" },' +
            '  "age": { "type": "integer", "minimum": 0, "maximum": 150 },' +
            '  "active": { "type": "boolean" }' +
            '},' +
            '"required": ["name", "age"]' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        String sampleJson = orchestrator.generateSampleJson();
        
        System.assertNotNull(sampleJson, 'Should generate sample data');
        Map<String, Object> sample = (Map<String, Object>) JSON.deserializeUntyped(sampleJson);
        
        System.assert(sample.containsKey('name'), 'Should have name');
        System.assert(sample.containsKey('age'), 'Should have age');
    }
    
    /**
     * Test schema info retrieval
     */
    @isTest
    static void testSchemaInfo() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string" },' +
            '  "age": { "type": "integer" },' +
            '  "tags": { "type": "array", "items": { "type": "string" } }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaSummary summary = orchestrator.getSchemaInfo();
        
        System.assertNotNull(summary, 'Should have schema summary');
        System.assertEquals(1, summary.objectCount, 'Should have object');
        System.assertEquals(1, summary.arrayCount, 'Should have array');
    }
    
    /**
     * Test validation error details
     */
    @isTest
    static void testValidationErrorDetails() {
        String schemaJson = '{ "type": "object", "properties": { "name": { "type": "string" } }, "required": ["name"] }';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        
        Map<String, Object> payload = new Map<String, Object>();
        
        ValidationResult result = orchestrator.validatePayload(payload);
        
        System.assert(result.getErrorCount() > 0, 'Should have errors');
        String details = result.getDetailedSummary();
        System.assertNotNull(details, 'Should have error details');
        System.assert(details.contains('ERRORS'), 'Should contain ERRORS section');
    }
}
