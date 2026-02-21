/**
 * Represents validation errors and results
 */
public class ValidationResult {
    public Boolean isValid { get; set; }
    public List<ValidationError> errors { get; set; }
    public List<String> warnings { get; set; }
    public Map<String, Object> debugInfo { get; set; }
    
    public ValidationResult() {
        this.errors = new List<ValidationError>();
        this.warnings = new List<String>();
        this.debugInfo = new Map<String, Object>();
        this.isValid = true;
    }
    
    public ValidationResult(Boolean valid) {
        this();
        this.isValid = valid;
    }
    
    public void addError(String message, String path, String validationType) {
        this.isValid = false;
        this.errors.add(new ValidationError(message, path, validationType));
    }
    
    public void addError(ValidationError error) {
        this.isValid = false;
        this.errors.add(error);
    }
    
    public void addWarning(String message) {
        this.warnings.add(message);
    }
    
    public Integer getErrorCount() {
        return this.errors.size();
    }
    
    public String getSummary() {
        return 'Valid: ' + this.isValid + ', Errors: ' + this.getErrorCount() + ', Warnings: ' + this.warnings.size();
    }
    
    public String getDetailedSummary() {
        String summary = getSummary() + '\n';
        if (!this.errors.isEmpty()) {
            summary += '=== ERRORS ===\n';
            for (ValidationError err : this.errors) {
                summary += err.getDetails() + '\n';
            }
        }
        if (!this.warnings.isEmpty()) {
            summary += '=== WARNINGS ===\n';
            for (String warn : this.warnings) {
                summary += '- ' + warn + '\n';
            }
        }
        return summary;
    }
}

/**
 * Represents a single validation error
 */
public class ValidationError {
    public String message { get; set; }
    public String jsonPath { get; set; }
    public String validationType { get; set; } // 'type', 'pattern', 'required', 'enum', 'allOf', 'oneOf', 'anyOf', 'conditional', etc.
    public Object expectedValue { get; set; }
    public Object actualValue { get; set; }
    public String schemaKeyword { get; set; } // The JSON Schema keyword that failed (e.g., 'pattern', 'minimum')
    
    public ValidationError() {}
    
    public ValidationError(String msg, String path, String type) {
        this.message = msg;
        this.jsonPath = path;
        this.validationType = type;
    }
    
    public ValidationError(String msg, String path, String type, Object expected, Object actual) {
        this(msg, path, type);
        this.expectedValue = expected;
        this.actualValue = actual;
    }
    
    public String getDetails() {
        return 'Path: ' + this.jsonPath + 
               ' | Type: ' + this.validationType + 
               ' | Message: ' + this.message +
               (this.expectedValue != null ? ' | Expected: ' + String.valueOf(this.expectedValue) : '') +
               (this.actualValue != null ? ' | Actual: ' + String.valueOf(this.actualValue) : '');
    }
}

/**
 * Represents the complete validation context for a payload being validated
 */
public class ValidationContext {
    public Object payload { get; set; }
    public SchemaNodeModel schemaNode { get; set; }
    public String currentPath { get; set; }
    public Integer depth { get; set; }
    public Map<String, Object> payloadData { get; set; } // For structured access
    public ValidationResult result { get; set; }
    public Map<String, SchemaNodeModel> definitions { get; set; } // Resolved $ref definitions
    
    public ValidationContext() {
        this.currentPath = '$';
        this.depth = 0;
        this.payloadData = new Map<String, Object>();
        this.result = new ValidationResult();
        this.definitions = new Map<String, SchemaNodeModel>();
    }
    
    public ValidationContext(Object payload, SchemaNodeModel schema) {
        this();
        this.payload = payload;
        this.schemaNode = schema;
    }
    
    public String getAndUpdatePath(String property) {
        String newPath = this.currentPath + '.' + property;
        return newPath;
    }
}
