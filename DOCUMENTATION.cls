// ============================================================================
// JSON SCHEMA DRAFT 7 PARSER & VALIDATOR FOR SALESFORCE APEX
// ============================================================================
// 
// Complete documentation and usage examples
// 
// ============================================================================

/**
 * QUICK START GUIDE
 * 
 * 1. PARSE A SCHEMA
 * ==================
 * String schemaJson = '{"type": "object", "properties": {...}}';
 * JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schemaJson);
 * SchemaNodeModel schema = orchestrator.parseSchema();
 * 
 * 2. VALIDATE DATA
 * ================
 * Map<String, Object> data = new Map<String, Object>();
 * data.put('name', 'John');
 * data.put('age', 30);
 * 
 * ValidationResult result = orchestrator.validatePayload(data);
 * if (result.isValid) {
 *     System.debug('Data is valid!');
 * } else {
 *     System.debug(result.getDetailedSummary());
 * }
 * 
 * 3. GENERATE SAMPLE DATA
 * =======================
 * String sampleJson = orchestrator.generateSampleJson();
 * System.debug(sampleJson);
 * 
 * 4. GET SCHEMA INFO
 * ==================
 * SchemaSummary info = orchestrator.getSchemaInfo();
 * System.debug(info.toReadableString());
 */

// ============================================================================
// CORE COMPONENTS
// ============================================================================

/**
 * JsonSchemaOrchestrator - Main entry point
 * 
 * This is the primary class you interact with. It orchestrates:
 * - Parsing JSON schemas
 * - Validating payloads
 * - Generating sample data
 * - Retrieving schema metadata
 * 
 * Methods:
 * - parseSchema() : SchemaNodeModel
 * - validatePayload(Object payload) : ValidationResult
 * - validateJsonString(String jsonString) : ValidationResult
 * - generateSampleJson() : String
 * - getSchemaInfo() : SchemaSummary
 * - getParsedSchema() : SchemaNodeModel
 * - getParser() : JsonSchemaParser
 * - getValidator() : SchemaValidator
 * - getGenerator() : DataPayloadGenerator
 */

/**
 * SchemaNodeModel - Represents a node in the schema tree
 * 
 * Contains all metadata for a schema property/node:
 * - nodeName: Name of the property
 * - nodeType: Type (object, array, string, number, integer, boolean, null)
 * - dataFormat: Format (email, uri, date, etc.)
 * - required: Whether field is required
 * - Constraints: pattern, minLength, maxLength, minimum, maximum, etc.
 * - Composition: allOf, anyOf, oneOf, not
 * - Conditional: if/then/else
 * - Relationships: properties (for objects), itemSchema (for arrays)
 * 
 * Properties:
 * - properties: Map of child properties (for objects)
 * - itemSchema: Schema for array items
 * - required: Boolean flag
 * - requiredProperties: List of required property names
 * - enumValues: List of allowed enum values
 * - constValue: Constant value
 * - allOfSchemas, anyOfSchemas, oneOfSchemas: Composition keywords
 * - ifCondition, thenSchema, elseSchema: Conditional schemas
 */

/**
 * JsonSchemaParser - Parses JSON Schema Draft 7
 * 
 * Handles:
 * - Type detection (string, number, object, array, etc.)
 * - Constraint parsing (min/max, pattern, length, etc.)
 * - Composition keywords (allOf, anyOf, oneOf, not)
 * - Conditional validation (if/then/else)
 * - References ($ref) to definitions
 * - Nested objects and arrays with recursion
 * 
 * Key method:
 * - parseSchema(String jsonSchemaString) : SchemaNodeModel
 */

/**
 * SchemaValidator - Validates payloads against schemas
 * 
 * Handles:
 * - Type validation
 * - String constraints (pattern, minLength, maxLength)
 * - Number constraints (minimum, maximum)
 * - Array constraints (minItems, maxItems, uniqueItems)
 * - Object constraints (required properties, additionalProperties)
 * - Enum and const validation
 * - Format validation (email, uri, date, etc.)
 * - Complex composition (allOf, anyOf, oneOf, not)
 * - Conditional validation (if/then/else)
 * 
 * Key method:
 * - validate(Object payload, SchemaNodeModel schema) : ValidationResult
 */

/**
 * DataPayloadGenerator - Generates sample data from schema
 * 
 * Handles:
 * - Generating sample values for each type
 * - Respecting constraints in generation
 * - Handling enum and const values
 * - Creating nested objects
 * - Creating arrays
 * - Generating data from Salesforce via SOQL
 * 
 * Key methods:
 * - generateSampleData() : Object
 * - generateFromSalesforce(String sobject, Map fieldMappings) : Object
 */

/**
 * ValidationResult - Contains validation results
 * 
 * Properties:
 * - isValid: Boolean indicating if validation passed
 * - errors: List of ValidationError objects
 * - warnings: List of warning messages
 * 
 * Methods:
 * - addError(String message, String path, String type)
 * - addWarning(String message)
 * - getErrorCount() : Integer
 * - getSummary() : String (brief)
 * - getDetailedSummary() : String (detailed with errors/warnings)
 */

/**
 * ValidationError - Individual validation error
 * 
 * Properties:
 * - message: Error message
 * - jsonPath: Path to the property in JSON
 * - validationType: Type of validation that failed
 * - expectedValue: Expected value
 * - actualValue: Actual value received
 */

// ============================================================================
// USAGE EXAMPLES
// ============================================================================

public class JsonSchemaExamples {
    
    // Example 1: Basic validation
    public static void example1_BasicValidation() {
        String schema = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string" },' +
            '  "age": { "type": "integer" }' +
            '},' +
            '"required": ["name"]' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        
        Map<String, Object> data = new Map<String, Object>();
        data.put('name', 'John Doe');
        data.put('age', 30);
        
        ValidationResult result = orchestrator.validatePayload(data);
        System.debug('Valid: ' + result.isValid);
        System.debug('Errors: ' + result.getErrorCount());
    }
    
    // Example 2: String pattern validation
    public static void example2_PatternValidation() {
        String schema = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "email": { "type": "string", "pattern": "^[a-z]+@[a-z]+\\\\.[a-z]+$" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        
        Map<String, Object> data1 = new Map<String, Object>();
        data1.put('email', 'user@example.com');
        
        ValidationResult result1 = orchestrator.validatePayload(data1);
        System.debug('Valid email: ' + result1.isValid);
        
        Map<String, Object> data2 = new Map<String, Object>();
        data2.put('email', 'invalid-email');
        
        ValidationResult result2 = orchestrator.validatePayload(data2);
        System.debug('Invalid email: ' + result2.isValid);
    }
    
    // Example 3: Enum and const validation
    public static void example3_EnumAndConst() {
        String schema = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "status": { "type": "string", "enum": ["active", "inactive", "pending"] },' +
            '  "version": { "type": "string", "const": "1.0" }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        
        Map<String, Object> data = new Map<String, Object>();
        data.put('status', 'active');
        data.put('version', '1.0');
        
        ValidationResult result = orchestrator.validatePayload(data);
        System.debug('Valid enum and const: ' + result.isValid);
    }
    
    // Example 4: Conditional validation (if/then/else)
    public static void example4_ConditionalValidation() {
        String schema = '{' +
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
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        
        // Business user - must have businessName
        Map<String, Object> business = new Map<String, Object>();
        business.put('userType', 'business');
        business.put('businessName', 'Acme Corp');
        
        ValidationResult result1 = orchestrator.validatePayload(business);
        System.debug('Valid business user: ' + result1.isValid);
        
        // Personal user - must have personalName
        Map<String, Object> personal = new Map<String, Object>();
        personal.put('userType', 'personal');
        personal.put('personalName', 'John Doe');
        
        ValidationResult result2 = orchestrator.validatePayload(personal);
        System.debug('Valid personal user: ' + result2.isValid);
    }
    
    // Example 5: Array validation
    public static void example5_ArrayValidation() {
        String schema = '{' +
            '"type": "array",' +
            '"items": { "type": "string" },' +
            '"minItems": 1,' +
            '"maxItems": 5,' +
            '"uniqueItems": true' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        
        List<Object> items = new List<Object>();
        items.add('item1');
        items.add('item2');
        items.add('item3');
        
        ValidationResult result = orchestrator.validatePayload(items);
        System.debug('Valid array: ' + result.isValid);
    }
    
    // Example 6: Nested objects
    public static void example6_NestedObjects() {
        String schema = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "person": {' +
            '    "type": "object",' +
            '    "properties": {' +
            '      "name": { "type": "string" },' +
            '      "age": { "type": "integer" },' +
            '      "address": {' +
            '        "type": "object",' +
            '        "properties": {' +
            '          "street": { "type": "string" },' +
            '          "city": { "type": "string" }' +
            '        }' +
            '      }' +
            '    }' +
            '  }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        
        Map<String, Object> data = new Map<String, Object>();
        Map<String, Object> person = new Map<String, Object>();
        Map<String, Object> address = new Map<String, Object>();
        
        address.put('street', '123 Main St');
        address.put('city', 'Springfield');
        
        person.put('name', 'John');
        person.put('age', 30);
        person.put('address', address);
        
        data.put('person', person);
        
        ValidationResult result = orchestrator.validatePayload(data);
        System.debug('Valid nested object: ' + result.isValid);
    }
    
    // Example 7: composition keywords - oneOf
    public static void example7_OneOfComposition() {
        String schema = '{' +
            '"oneOf": [' +
            '  { "type": "string" },' +
            '  { "type": "integer" },' +
            '  { "type": "boolean" }' +
            ']' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        
        ValidationResult result1 = orchestrator.validatePayload('test');
        System.debug('String valid: ' + result1.isValid);
        
        ValidationResult result2 = orchestrator.validatePayload(42);
        System.debug('Integer valid: ' + result2.isValid);
    }
    
    // Example 8: Generate sample data
    public static void example8_GenerateSampleData() {
        String schema = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "id": { "type": "integer", "minimum": 1 },' +
            '  "name": { "type": "string", "minLength": 3, "maxLength": 50 },' +
            '  "email": { "type": "string", "format": "email" },' +
            '  "tags": { "type": "array", "items": { "type": "string" } },' +
            '  "status": { "type": "string", "enum": ["active", "inactive"] }' +
            '}' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        String sampleJson = orchestrator.generateSampleJson();
        
        System.debug('Generated JSON: ' + sampleJson);
        
        Map<String, Object> sample = (Map<String, Object>) JSON.deserializeUntyped(sampleJson);
        System.debug('Sample data generated successfully');
        
        // Validate that generated data conforms to schema!
        ValidationResult result = orchestrator.validatePayload(sample);
        System.debug('Generated data is valid: ' + result.isValid);
    }
    
    // Example 9: Validate JSON string
    public static void example9_ValidateJsonString() {
        String schema = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string" }' +
            '},' +
            '"required": ["name"]' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        
        String jsonString = '{ "name": "John" }';
        ValidationResult result = orchestrator.validateJsonString(jsonString);
        
        System.debug('JSON valid: ' + result.isValid);
        if (!result.isValid) {
            System.debug(result.getDetailedSummary());
        }
    }
    
    // Example 10: Get schema information
    public static void example10_GetSchemaInfo() {
        String schema = '{' +
            '"type": "object",' +
            '"properties": {' +
            '  "name": { "type": "string" },' +
            '  "age": { "type": "integer" },' +
            '  "items": { "type": "array", "items": { "type": "string" } }' +
            '},' +
            '"required": ["name"]' +
            '}';
        
        JsonSchemaOrchestrator orchestrator = new JsonSchemaOrchestrator(schema);
        SchemaSummary info = orchestrator.getSchemaInfo();
        
        System.debug(info.toReadableString());
        System.debug('Total nodes: ' + info.totalNodes);
        System.debug('Objects: ' + info.objectCount);
        System.debug('Arrays: ' + info.arrayCount);
        System.debug('Max depth: ' + info.maxDepth);
    }
}

// ============================================================================
// ADVANCED FEATURES
// ============================================================================

/**
 * SUPPORTED DRAFT 7 KEYWORDS:
 * - type: Specify data type
 * - properties: Define object properties
 * - required: Mark properties as required
 * - enum: List allowed values
 * - const: Define constant value
 * - pattern: Regex pattern for strings
 * - minLength/maxLength: String length constraints
 * - minimum/maximum: Number constraints
 * - minItems/maxItems: Array length constraints
 * - uniqueItems: Require unique array items
 * - items: Define array item schema
 * - allOf: All conditions must be satisfied
 * - anyOf: At least one condition must be satisfied
 * - oneOf: Exactly one condition must be satisfied
 * - not: Negation
 * - if/then/else: Conditional validation
 * - format: String format validation (email, uri, date, etc.)
 * - $ref: Reference to definition
 * - additionalProperties: Control extra properties
 * - patternProperties: Pattern-based properties
 */

/**
 * VALIDATION TYPES:
 * - type: Type mismatch
 * - required: Missing required field
 * - pattern: String doesn't match pattern
 * - minLength/maxLength: String length violated
 * - minimum/maximum: Number constraint violated
 * - minItems/maxItems: Array size constraint violated
 * - uniqueItems: Duplicate array items
 * - enum: Value not in enum list
 * - const: Value doesn't match const
 * - format: Invalid format
 * - additionalProperties: Disallowed additional property
 * - allOf: Doesn't satisfy all schemas
 * - anyOf: Doesn't satisfy any schema
 * - oneOf: Doesn't satisfy exactly one schema
 * - not: Matches the not schema
 * - conditional: Conditional validation failed
 */

/**
 * UTILITY FUNCTIONS (SchemaUtilities class):
 * - coerceToType(): Convert values to schema type
 * - mergeObjects(): Merge JSON objects
 * - deepMergeObjects(): Deep merge JSON objects
 * - getValueByPath(): Access nested values
 * - setValueByPath(): Set nested values
 * - matchesPattern(): Test string against pattern
 * - deepEquals(): Deep comparison
 * - cloneNode(): Clone schema node
 * - getAllPaths(): Get all paths in schema
 * - isValidRegex(): Validate regex pattern
 * - nodeToString(): Convert node to string
 */

/**
 * FORMAT VALIDATORS (FormatValidator class):
 * - email: email@example.com
 * - uri/url: https://example.com
 * - date: 2024-02-22
 * - time: 14:30:00
 * - date-time: 2024-02-22T14:30:00Z
 * - uuid: 550e8400-e29b-41d4-a716-446655440000
 * - ipv4: 192.168.1.1
 * - ipv6: 2001:db8::1
 * - hostname: example.com
 * - json-pointer: /path/to/property
 */

// ============================================================================
// BEST PRACTICES
// ============================================================================

/**
 * 1. ALWAYS PARSE FIRST
 *    orchestrator.parseSchema() - Do this once and reuse
 * 
 * 2. CHECK VALIDATION RESULTS
 *    if (result.isValid) { ... } else { result.getDetailedSummary() }
 * 
 * 3. USE PATH IN ERRORS
 *    error.jsonPath - Helps locate problematic data
 * 
 * 4. VALIDATE EARLY
 *    Validate data as soon as received
 * 
 * 5. CREATE SAMPLE DATA FOR TESTING
 *    orchestrator.generateSampleJson()
 * 
 * 6. USE SCHEMA INFO FOR DEBUGGING
 *    orchestrator.getSchemaInfo().toReadableString()
 * 
 * 7. HANDLE NULL DATA
 *    Schema validator handles nulls appropriately
 * 
 * 8. REUSE ORCHESTRATOR INSTANCES
 *    Parse schema once, validate multiple payloads
 */
