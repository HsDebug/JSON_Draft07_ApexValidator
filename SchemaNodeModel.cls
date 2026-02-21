/**
 * Represents a single node in the JSON Schema tree
 * Stores all metadata about a property/node including type, validation rules, etc.
 */
public class SchemaNodeModel {
    public String nodeName { get; set; }
    public String nodeType { get; set; } // 'object', 'array', 'string', 'number', 'integer', 'boolean', 'null'
    public String dataFormat { get; set; } // 'date', 'time', 'email', 'uri', etc.
    public String description { get; set; }
    public String defaultValue { get; set; }
    
    // Basic constraints
    public Boolean required { get; set; }
    public String pattern { get; set; } // Regex pattern
    public Integer minLength { get; set; }
    public Integer maxLength { get; set; }
    public Decimal minimum { get; set; }
    public Decimal maximum { get; set; }
    public Integer minItems { get; set; }
    public Integer maxItems { get; set; }
    public Boolean uniqueItems { get; set; }
    
    // Advanced constraints
    public Object constValue { get; set; } // const keyword
    public List<Object> enumValues { get; set; } // enum keyword
    
    // Array/Object properties
    public SchemaNodeModel itemSchema { get; set; } // For array items
    public Map<String, SchemaNodeModel> properties { get; set; } // For objects
    public List<String> requiredProperties { get; set; } // Required properties list
    public Map<String, String> patternProperties { get; set; } // Pattern-based properties
    public Boolean additionalProperties { get; set; }
    
    // Validation composition
    public List<SchemaNodeModel> allOfSchemas { get; set; } // allOf
    public List<SchemaNodeModel> anyOfSchemas { get; set; } // anyOf
    public List<SchemaNodeModel> oneOfSchemas { get; set; } // oneOf
    public SchemaNodeModel notSchema { get; set; } // not
    
    // Conditional validation (if/then/else)
    public SchemaNodeModel ifCondition { get; set; }
    public SchemaNodeModel thenSchema { get; set; }
    public SchemaNodeModel elseSchema { get; set; }
    
    // References
    public String refPath { get; set; } // $ref path
    public SchemaNodeModel resolvedRef { get; set; } // Resolved reference
    
    // SObject mapping
    public String sobjectFieldName { get; set; }
    public String sobjectName { get; set; }
    public Boolean isRelationship { get; set; }
    
    // Parent/child relationships
    public SchemaNodeModel parentNode { get; set; }
    public List<SchemaNodeModel> childNodes { get; set; }
    
    // Path tracking
    public String jsonPath { get; set; } // e.g., "properties.authentication.properties.method"
    public Integer depth { get; set; }
    
    public SchemaNodeModel() {
        this.properties = new Map<String, SchemaNodeModel>();
        this.requiredProperties = new List<String>();
        this.patternProperties = new Map<String, String>();
        this.enumValues = new List<Object>();
        this.childNodes = new List<SchemaNodeModel>();
        this.allOfSchemas = new List<SchemaNodeModel>();
        this.anyOfSchemas = new List<SchemaNodeModel>();
        this.oneOfSchemas = new List<SchemaNodeModel>();
        this.additionalProperties = true;
        this.required = false;
        this.uniqueItems = false;
        this.depth = 0;
    }
    
    public SchemaNodeModel(String name, String type) {
        this();
        this.nodeName = name;
        this.nodeType = type;
    }
    
    public Boolean isComposite() {
        return nodeType == 'object' || nodeType == 'array';
    }
    
    public Boolean hasValidationComposition() {
        return !allOfSchemas.isEmpty() || !anyOfSchemas.isEmpty() || 
               !oneOfSchemas.isEmpty() || notSchema != null;
    }
    
    public Boolean hasConditionalValidation() {
        return ifCondition != null;
    }
    
    public Boolean isReference() {
        return refPath != null;
    }
}
