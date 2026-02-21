/**
 * Main orchestrator for the JSON Schema Parser and Validator
 * This is the public interface that brings together all components
 */
public class JsonSchemaOrchestrator {
    private String schemaJson;
    private SchemaNodeModel parsedSchema;
    private JsonSchemaParser parser;
    private SchemaValidator validator;
    private DataPayloadGenerator generator;
    
    /**
     * Constructor with JSON schema string
     */
    public JsonSchemaOrchestrator(String jsonSchemaString) {
        this.schemaJson = jsonSchemaString;
        this.parser = new JsonSchemaParser();
        this.validator = new SchemaValidator();
    }
    
    /**
     * Parse the schema (must be called before validation or generation)
     */
    public SchemaNodeModel parseSchema() {
        this.parsedSchema = parser.parseSchema(schemaJson);
        this.generator = new DataPayloadGenerator(parsedSchema);
        return this.parsedSchema;
    }
    
    /**
     * Get the parsed schema
     */
    public SchemaNodeModel getParsedSchema() {
        if (this.parsedSchema == null) {
            parseSchema();
        }
        return this.parsedSchema;
    }
    
    /**
     * Validate a JSON payload against the schema
     */
    public ValidationResult validatePayload(Object payload) {
        if (this.parsedSchema == null) {
            parseSchema();
        }
        return validator.validate(payload, this.parsedSchema);
    }
    
    /**
     * Validate a JSON string against the schema
     */
    public ValidationResult validateJsonString(String jsonString) {
        try {
            Object payload = JSON.deserializeUntyped(jsonString);
            return validatePayload(payload);
        } catch (Exception e) {
            ValidationResult result = new ValidationResult(false);
            result.addError('Invalid JSON: ' + e.getMessage(), '$', 'json_parse');
            return result;
        }
    }
    
    /**
     * Generate sample data conforming to the schema
     */
    public String generateSampleJson() {
        if (this.generator == null) {
            parseSchema();
        }
        Object sampleData = this.generator.generateSampleData();
        return JSON.serialize(sampleData);
    }
    
    /**
     * Get the schema summary
     */
    public SchemaSummary getSchemaInfo() {
        if (this.parsedSchema == null) {
            parseSchema();
        }
        return new SchemaSummary(this.parsedSchema);
    }
    
    /**
     * Get parser instance
     */
    public JsonSchemaParser getParser() {
        return this.parser;
    }
    
    /**
     * Get validator instance
     */
    public SchemaValidator getValidator() {
        return this.validator;
    }
    
    /**
     * Get generator instance
     */
    public DataPayloadGenerator getGenerator() {
        if (this.generator == null) {
            if (this.parsedSchema == null) {
                parseSchema();
            }
            this.generator = new DataPayloadGenerator(this.parsedSchema);
        }
        return this.generator;
    }
}

/**
 * Schema summary/metadata
 */
public class SchemaSummary {
    public Integer totalNodes { get; set; }
    public Integer maxDepth { get; set; }
    public Integer objectCount { get; set; }
    public Integer arrayCount { get; set; }
    public Integer stringCount { get; set; }
    public Integer numberCount { get; set; }
    public List<String> allProperties { get; set; }
    public List<String> requiredProperties { get; set; }
    public Boolean hasComposition { get; set; }
    public Boolean hasConditionals { get; set; }
    public Boolean hasReferences { get; set; }
    
    public SchemaSummary(SchemaNodeModel rootNode) {
        this.allProperties = new List<String>();
        this.requiredProperties = new List<String>();
        this.objectCount = 0;
        this.arrayCount = 0;
        this.stringCount = 0;
        this.numberCount = 0;
        this.totalNodes = 0;
        this.maxDepth = 0;
        this.hasComposition = false;
        this.hasConditionals = false;
        this.hasReferences = false;
        
        analyzeNode(rootNode, 0);
    }
    
    private void analyzeNode(SchemaNodeModel node, Integer currentDepth) {
        if (node == null) {
            return;
        }
        
        this.totalNodes++;
        this.maxDepth = Math.max(this.maxDepth, currentDepth);
        
        switch on node.nodeType {
            when 'object' {
                this.objectCount++;
            }
            when 'array' {
                this.arrayCount++;
            }
            when 'string' {
                this.stringCount++;
            }
            when 'number', 'integer' {
                this.numberCount++;
            }
        }
        
        if (node.properties != null) {
            for (String propName : node.properties.keySet()) {
                this.allProperties.add(propName);
                analyzeNode(node.properties.get(propName), currentDepth + 1);
            }
        }
        
        for (String req : node.requiredProperties) {
            this.requiredProperties.add(req);
        }
        
        if (node.hasValidationComposition()) {
            this.hasComposition = true;
        }
        
        if (node.hasConditionalValidation()) {
            this.hasConditionals = true;
        }
        
        if (node.isReference()) {
            this.hasReferences = true;
        }
        
        if (node.itemSchema != null) {
            analyzeNode(node.itemSchema, currentDepth + 1);
        }
        
        for (SchemaNodeModel child : node.childNodes) {
            analyzeNode(child, currentDepth + 1);
        }
    }
    
    public String toReadableString() {
        String summary = '';
        summary += 'Schema Summary\n';
        summary += '==============\n';
        summary += 'Total Nodes: ' + totalNodes + '\n';
        summary += 'Max Depth: ' + maxDepth + '\n';
        summary += 'Object Count: ' + objectCount + '\n';
        summary += 'Array Count: ' + arrayCount + '\n';
        summary += 'String Count: ' + stringCount + '\n';
        summary += 'Number Count: ' + numberCount + '\n';
        summary += 'Has Composition (allOf/anyOf/oneOf): ' + hasComposition + '\n';
        summary += 'Has Conditionals (if/then/else): ' + hasConditionals + '\n';
        summary += 'Has References ($ref): ' + hasReferences + '\n';
        summary += 'Required Properties: ' + String.join(requiredProperties, ', ') + '\n';
        return summary;
    }
}
