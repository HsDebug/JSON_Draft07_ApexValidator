/**
 * Test suite for Schema Parser and Data Generation
 */
@isTest
public class ParserAndGeneratorTest {
    
    /**
     * Test parsing schema with definitions and references
     */
    @isTest
    static void testParsingWithDefinitions() {
        String schemaJson = '{' +
            '"$schema": "http://json-schema.org/draft-07/schema#",' +
            '"definitions": {' +
            '  "address": {' +
            '    "type": "object",' +
            '    "properties": {' +
            '      "street": { "type": "string" },' +
            '      "city": { "type": "string" }' +
            '    }' +
            '  }' +
            '},' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string" },' +
            '  "homeAddress": { "$ref": "#/definitions/address" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        System.assertNotNull(schema, 'Should parse schema with definitions');
        System.assert(schema.properties.containsKey('homeAddress'), 'Should have homeAddress property');
        
        SchemaNodeModel homeAddressNode = schema.properties.get('homeAddress');
        System.assertNotNull(homeAddressNode.refPath, 'homeAddress should have refPath');
    }
    
    /**
     * Test parsing schema with complex constraints
     */
    @isTest
    static void testParsingComplexConstraints() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "email": { "type": "string", "format": "email", "minLength": 5, "maxLength": 255 },' +
            '  "age": { "type": "integer", "minimum": 0, "maximum": 150 },' +
            '  "score": { "type": "number", "minimum": 0.0, "maximum": 100.0 }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        SchemaNodeModel emailNode = schema.properties.get('email');
        System.assertEquals('email', emailNode.dataFormat, 'Should parse format');
        System.assertEquals(5, emailNode.minLength, 'Should parse minLength');
        System.assertEquals(255, emailNode.maxLength, 'Should parse maxLength');
        
        SchemaNodeModel ageNode = schema.properties.get('age');
        System.assertNotNull(ageNode.minimum, 'Should parse minimum');
        System.assertNotNull(ageNode.maximum, 'Should parse maximum');
    }
    
    /**
     * Test generating sample data
     */
    @isTest
    static void testGenerateSampleData() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "id": { "type": "integer" },' +
            '  "name": { "type": "string" },' +
            '  "active": { "type": "boolean" },' +
            '  "tags": { "type": "array", "items": { "type": "string" } }' +
            '},' +
            '"required": ["id", "name"]' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        String sampleJson = orchestrator.generateSampleJson();
        
        System.assertNotNull(sampleJson, 'Should generate sample JSON');
        
        Map<String, Object> sample = (Map<String, Object>) JSON.deserializeUntyped(sampleJson);
        System.assert(sample.containsKey('id'), 'Sample should have id');
        System.assert(sample.containsKey('name'), 'Sample should have name');
        System.assert(sample.containsKey('active'), 'Sample should have active');
        System.assert(sample.containsKey('tags'), 'Sample should have tags');
    }
    
    /**
     * Test generating sample data respects constraints
     */
    @isTest
    static void testGenerateSampleDataWithConstraints() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "score": { "type": "integer", "minimum": 0, "maximum": 100 },' +
            '  "count": { "type": "integer", "minimum": 1, "maximum": 10 }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        DataPayloadGenerator generator = orchestrator.getGenerator();
        
        Object sampleData = generator.generateSampleData();
        Map<String, Object> sample = (Map<String, Object>) sampleData;
        
        Integer score = Integer.valueOf(String.valueOf(sample.get('score')));
        System.assert(score >= 0 && score <= 100, 'Score should be within constraints');
        
        Integer count = Integer.valueOf(String.valueOf(sample.get('count')));
        System.assert(count >= 1 && count <= 10, 'Count should be within constraints');
    }
    
    /**
     * Test generating sample data with enum
     */
    @isTest
    static void testGenerateSampleDataWithEnum() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "status": { "type": "string", "enum": ["active", "inactive", "pending"] }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        String sampleJson = orchestrator.generateSampleJson();
        
        Map<String, Object> sample = (Map<String, Object>) JSON.deserializeUntyped(sampleJson);
        String status = (String) sample.get('status');
        
        System.assert(status == 'active' || status == 'inactive' || status == 'pending', 
            'Generated status should be from enum');
    }
    
    /**
     * Test generating sample data with const
     */
    @isTest
    static void testGenerateSampleDataWithConst() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "version": { "type": "string", "const": "1.0" },' +
            '  "type": { "type": "string", "const": "document" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        String sampleJson = orchestrator.generateSampleJson();
        
        Map<String, Object> sample = (Map<String, Object>) JSON.deserializeUntyped(sampleJson);
        System.assertEquals('1.0', sample.get('version'), 'Should use const value');
        System.assertEquals('document', sample.get('type'), 'Should use const value');
    }
    
    /**
     * Test generating sample data with array
     */
    @isTest
    static void testGenerateSampleDataWithArray() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "items": {' +
            '    "type": "array",' +
            '    "items": { "type": "string" },' +
            '    "minItems": 1,' +
            '    "maxItems": 5' +
            '  }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        String sampleJson = orchestrator.generateSampleJson();
        
        Map<String, Object> sample = (Map<String, Object>) JSON.deserializeUntyped(sampleJson);
        List<Object> items = (List<Object>) sample.get('items');
        
        System.assertNotNull(items, 'Should generate array');
        System.assert(items.size() >= 1, 'Array should have minItems');
    }
    
    /**
     * Test parsing complex schema from sample file
     */
    @isTest
    static void testParseComplexRealWorldSchema() {
        String schemaJson = '{' +
            '"$schema": "http://json-schema.org/draft-07/schema#",' +
            '"title": "Configuration Schema",' +
            '"type": "object",' +
            '"properties": {' +
            '  "systemId": { "type": "string", "pattern": "^SYS-[A-Z0-9]{8}$" },' +
            '  "environment": { "type": "string", "enum": ["dev", "stg", "prd"] },' +
            '  "regions": {' +
            '    "type": "array",' +
            '    "items": { "type": "string" },' +
            '    "minItems": 1,' +
            '    "uniqueItems": true' +
            '  },' +
            '  "resources": {' +
            '    "type": "object",' +
            '    "properties": {' +
            '      "cpu": { "type": "number", "minimum": 0.1, "maximum": 64 },' +
            '      "memory": { "type": "number", "minimum": 128, "maximum": 524288 }' +
            '    },' +
            '    "required": ["cpu", "memory"]' +
            '  }' +
            '},' +
            '"required": ["systemId", "environment", "regions"]' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaNodeModel schema = orchestrator.parseSchema();
        
        System.assertNotNull(schema, 'Should parse complex schema');
        System.assertEquals('object', schema.nodeType, 'Root should be object');
        System.assertEquals(4, schema.properties.size(), 'Should have 4 properties');
        System.assertEquals(3, schema.requiredProperties.size(), 'Should have 3 required properties');
        
        // Check nested structure
        SchemaNodeModel resourcesNode = schema.properties.get('resources');
        System.assertNotNull(resourcesNode, 'Should have resources property');
        System.assertEquals('object', resourcesNode.nodeType, 'resources should be object');
        System.assertEquals(2, resourcesNode.properties.size(), 'resources should have 2 properties');
    }
    
    /**
     * Test schema info with detailed breakdown
     */
    @isTest
    static void testSchemaInfoDetailed() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "string1": { "type": "string" },' +
            '  "number1": { "type": "number" },' +
            '  "integer1": { "type": "integer" },' +
            '  "array1": { "type": "array", "items": { "type": "string" } },' +
            '  "object1": { "type": "object", "properties": { "nested": { "type": "string" } } }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        SchemaSummary summary = orchestrator.getSchemaInfo();
        
        System.assertEquals(1, summary.objectCount, 'Should detect root object');
        System.assertEquals(1, summary.arrayCount, 'Should detect array');
        System.assertEquals(2, summary.stringCount, 'Should detect string types');
        System.assertEquals(2, summary.numberCount, 'Should detect numeric types');
        
        String readableText = summary.toReadableString();
        System.assertNotNull(readableText, 'Should generate readable summary');
        System.assert(readableText.contains('Schema Summary'), 'Should contain title');
    }
    
    /**
     * Test schema utilities
     */
    @isTest
    static void testSchemaUtilities() {
        // Test coercion
        Object strValue = SchemaUtilities.coerceToType('42', 
            new SchemaNodeModel('test', 'integer'));
        System.assert(strValue instanceof Integer, 'Should coerce to integer');
        
        // Test path access
        Map<String, Object> obj = new Map<String, Object>();
        Map<String, Object> nested = new Map<String, Object>();
        nested.put('value', 'test');
        obj.put('level1', nested);
        
        Object foundValue = SchemaUtilities.getValueByPath(obj, 'level1.value');
        System.assertEquals('test', foundValue, 'Should find nested value');
        
        // Test pattern matching
        Boolean isValid = SchemaUtilities.isValidRegex('^[A-Z]{2}\\d{3}$');
        System.assert(isValid, 'Should validate regex pattern');
        
        // Test node cloning
        SchemaNodeModel original = new SchemaNodeModel('test', 'string');
        original.minLength = 5;
        original.maxLength = 10;
        
        SchemaNodeModel cloned = SchemaUtilities.cloneNode(original);
        System.assertEquals(original.minLength, cloned.minLength, 'Clone should have same minLength');
        System.assertEquals(original.maxLength, cloned.maxLength, 'Clone should have same maxLength');
    }
    
    /**
     * Test format validator
     */
    @isTest
    static void testFormatValidator() {
        System.assert(FormatValidator.validate('user@example.com', 'email'), 'Should validate email');
        System.assertEquals(false, FormatValidator.validate('invalid-email', 'email'), 'Should reject invalid email');
        
        System.assert(FormatValidator.validate('2024-02-22', 'date'), 'Should validate date');
        System.assert(FormatValidator.validate('https://example.com', 'uri'), 'Should validate URI');
        System.assert(FormatValidator.validate('192.168.1.1', 'ipv4'), 'Should validate IPv4');
    }
    
    /**
     * Test generating data with format constraints
     */
    @isTest
    static void testGenerateDataWithFormats() {
        String schemaJson = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "email": { "type": "string", "format": "email" },' +
            '  "website": { "type": "string", "format": "uri" },' +
            '  "created": { "type": "string", "format": "date-time" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
        String sampleJson = orchestrator.generateSampleJson();
        
        Map<String, Object> sample = (Map<String, Object>) JSON.deserializeUntyped(sampleJson);
        
        String email = (String) sample.get('email');
        String website = (String) sample.get('website');
        String created = (String) sample.get('created');
        
        System.assertNotNull(email, 'Should generate email');
        System.assertNotNull(website, 'Should generate website');
        System.assertNotNull(created, 'Should generate date-time');
    }
}
