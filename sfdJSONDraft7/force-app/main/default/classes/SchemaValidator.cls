/**
 * Main validation engine for Schema Validator (The Gatekeeper)
 * Handles all Draft 7 validation rules including complex composition and conditional validations
 */
public class SchemaValidator {
    private ValidationContext context;
    private Map<String, String> patternCache = new Map<String, String>();
    private static final Integer MAX_VALIDATION_DEPTH = 100;
    
    public SchemaValidator() {
        this.context = new ValidationContext();
    }
    
    /**
     * Validate a JSON payload against a schema
     */
    public ValidationResult validate(Object payload, SchemaNodeModel schema) {
        this.context = new ValidationContext(payload, schema);
        
        try {
            validateNode(payload, schema, '$');
        } catch (Exception e) {
            context.result.addError('Validation failed with exception: ' + e.getMessage(), '$', 'exception');
        }
        
        return context.result;
    }
    
    /**
     * Main validation recursive function
     */
    private void validateNode(Object value, SchemaNodeModel schema, String path) {
        if (schema == null) {
            return;
        }
        
        // Handle $ref
        if (schema.isReference() && schema.resolvedRef != null) {
            validateNode(value, schema.resolvedRef, path);
            return;
        }
        
        // Type validation
        validateType(value, schema, path);
        
        // Null check for remaining validations
        if (value == null) {
            if (schema.required) {
                context.result.addError('Null value for required field', path, 'required');
            }
            return;
        }
        
        // String validations
        if (schema.nodeType == 'string' && value instanceof String) {
            validateString((String) value, schema, path);
        }
        
        // Number validations
        if ((schema.nodeType == 'number' || schema.nodeType == 'integer') && 
            (value instanceof Decimal || value instanceof Integer)) {
            validateNumber(value, schema, path);
        }
        
        // Object validations
        if (schema.nodeType == 'object' && value instanceof Map<String, Object>) {
            validateObject((Map<String, Object>) value, schema, path);
        }
        
        // Array validations
        if (schema.nodeType == 'array' && value instanceof List<Object>) {
            validateArray((List<Object>) value, schema, path);
        }
        
        // Enum validation
        if (!schema.enumValues.isEmpty() && !validateEnum(value, schema)) {
            context.result.addError('Value not in enum list', path, 'enum', schema.enumValues, value);
        }
        
        // Const validation
        if (schema.constValue != null && !value.equals(schema.constValue)) {
            context.result.addError('Value does not match const', path, 'const', schema.constValue, value);
        }
        
        // Composition validations
        validateComposition(value, schema, path);
        
        // Conditional validations
        validateConditional(value, schema, path);
    }
    
    /**
     * Validate type constraint
     */
    private void validateType(Object value, SchemaNodeModel schema, String path) {
        if (schema.nodeType == null || schema.nodeType.isEmpty()) {
            return;
        }
        
        String actualType = getValueType(value);
        
        if (value == null) {
            if (schema.nodeType != 'null') {
                // Don't error on null unless required
            }
            return;
        }
        
        Boolean typeMatches = false;
        
        switch on schema.nodeType {
            when 'string' {
                typeMatches = value instanceof String;
            }
            when 'number' {
                typeMatches = value instanceof Decimal || value instanceof Integer;
            }
            when 'integer' {
                typeMatches = value instanceof Integer || (value instanceof String && isInteger((String) value));
            }
            when 'boolean' {
                typeMatches = value instanceof Boolean;
            }
            when 'object' {
                typeMatches = value instanceof Map<String, Object>;
            }
            when 'array' {
                typeMatches = value instanceof List<Object>;
            }
            when 'null' {
                typeMatches = value == null;
            }
        }
        
        if (!typeMatches) {
            context.result.addError('Expected type ' + schema.nodeType + ' but got ' + actualType, path, 'type', schema.nodeType, actualType);
        }
    }
    
    /**
     * Validate string constraints
     */
    private void validateString(String value, SchemaNodeModel schema, String path) {
        // MinLength
        if (schema.minLength != null && value.length() < schema.minLength) {
            context.result.addError('String length ' + value.length() + ' is less than minLength ' + schema.minLength, path, 'minLength', schema.minLength, value.length());
        }
        
        // MaxLength
        if (schema.maxLength != null && value.length() > schema.maxLength) {
            context.result.addError('String length ' + value.length() + ' exceeds maxLength ' + schema.maxLength, path, 'maxLength', schema.maxLength, value.length());
        }
        
        // Pattern
        if (schema.pattern != null && !value.matches(schema.pattern)) {
            context.result.addError('String does not match pattern: ' + schema.pattern, path, 'pattern', schema.pattern, value);
        }
        
        // Format validation
        if (schema.dataFormat != null) {
            validateFormat(value, schema.dataFormat, path);
        }
    }
    
    /**
     * Validate number constraints
     */
    private void validateNumber(Object value, SchemaNodeModel schema, String path) {
        Decimal numValue = value instanceof Decimal ? (Decimal) value : Decimal.valueOf(String.valueOf(value));
        
        // Minimum
        if (schema.minimum != null && numValue < schema.minimum) {
            context.result.addError('Value ' + numValue + ' is less than minimum ' + schema.minimum, path, 'minimum', schema.minimum, numValue);
        }
        
        // Maximum
        if (schema.maximum != null && numValue > schema.maximum) {
            context.result.addError('Value ' + numValue + ' exceeds maximum ' + schema.maximum, path, 'maximum', schema.maximum, numValue);
        }
    }
    
    /**
     * Validate object constraints
     */
    private void validateObject(Map<String, Object> objValue, SchemaNodeModel schema, String path) {
        // Check required properties
        for (String requiredProp : schema.requiredProperties) {
            if (!objValue.containsKey(requiredProp)) {
                context.result.addError('Required property missing: ' + requiredProp, path + '.' + requiredProp, 'required');
            }
        }
        
        // Validate properties
        for (String propName : objValue.keySet()) {
            Object propValue = objValue.get(propName);
            String propPath = path + '.' + propName;
            
            if (schema.properties.containsKey(propName)) {
                SchemaNodeModel propSchema = schema.properties.get(propName);
                validateNode(propValue, propSchema, propPath);
            } else if (!schema.patternProperties.isEmpty()) {
                // Check pattern properties
                Boolean matchedPattern = false;
                for (String pattern : schema.patternProperties.keySet()) {
                    if (propName.matches(pattern)) {
                        matchedPattern = true;
                        // TODO: validate against pattern schema
                        break;
                    }
                }
                
                if (!matchedPattern && !schema.additionalProperties) {
                    context.result.addError('Additional property not allowed: ' + propName, propPath, 'additionalProperties');
                }
            } else if (!schema.additionalProperties) {
                context.result.addError('Additional property not allowed: ' + propName, propPath, 'additionalProperties');
            }
        }
    }
    
    /**
     * Validate array constraints
     */
    private void validateArray(List<Object> arrValue, SchemaNodeModel schema, String path) {
        // MinItems
        if (schema.minItems != null && arrValue.size() < schema.minItems) {
            context.result.addError('Array size ' + arrValue.size() + ' is less than minItems ' + schema.minItems, path, 'minItems', schema.minItems, arrValue.size());
        }
        
        // MaxItems
        if (schema.maxItems != null && arrValue.size() > schema.maxItems) {
            context.result.addError('Array size ' + arrValue.size() + ' exceeds maxItems ' + schema.maxItems, path, 'maxItems', schema.maxItems, arrValue.size());
        }
        
        // UniqueItems
        if (schema.uniqueItems && !validateUniqueItems(arrValue)) {
            context.result.addError('Array contains duplicate items', path, 'uniqueItems');
        }
        
        // Validate items
        if (schema.itemSchema != null) {
            for (Integer i = 0; i < arrValue.size(); i++) {
                validateNode(arrValue.get(i), schema.itemSchema, path + '[' + i + ']');
            }
        }
    }
    
    /**
     * Validate enum constraint
     */
    private Boolean validateEnum(Object value, SchemaNodeModel schema) {
        for (Object enumVal : schema.enumValues) {
            if (value.equals(enumVal)) {
                return true;
            }
        }
        return false;
    }
    
    /**
     * Validate composition keywords (allOf, anyOf, oneOf, not)
     */
    private void validateComposition(Object value, SchemaNodeModel schema, String path) {
        // allOf - must satisfy ALL schemas
        if (!schema.allOfSchemas.isEmpty()) {
            for (Integer i = 0; i < schema.allOfSchemas.size(); i++) {
                SchemaNodeModel allOfSchema = schema.allOfSchemas.get(i);
                ValidationContext tempContext = this.context;
                this.context = new ValidationContext(value, allOfSchema);
                validateNode(value, allOfSchema, path);
                Integer errorCountBefore = tempContext.result.getErrorCount();
                
                // Merge errors
                for (ValidationError err : this.context.result.errors) {
                    tempContext.result.addError(err);
                }
                
                this.context = tempContext;
            }
        }
        
        // anyOf - must satisfy AT LEAST ONE schema
        if (!schema.anyOfSchemas.isEmpty()) {
            Boolean anyValid = false;
            List<ValidationError> anyOfErrors = new List<ValidationError>();
            
            for (SchemaNodeModel anyOfSchema : schema.anyOfSchemas) {
                ValidationContext tempContext = new ValidationContext(value, anyOfSchema);
                tempContext.result = new ValidationResult();
                
                validateNodeInContext(value, anyOfSchema, path, tempContext);
                
                if (tempContext.result.isValid) {
                    anyValid = true;
                    break;
                } else {
                    anyOfErrors.addAll(tempContext.result.errors);
                }
            }
            
            if (!anyValid) {
                context.result.addError('Value does not match any of the anyOf schemas', path, 'anyOf');
            }
        }
        
        // oneOf - must satisfy EXACTLY ONE schema
        if (!schema.oneOfSchemas.isEmpty()) {
            Integer validCount = 0;
            List<ValidationError> oneOfErrors = new List<ValidationError>();
            
            for (SchemaNodeModel oneOfSchema : schema.oneOfSchemas) {
                ValidationContext tempContext = new ValidationContext(value, oneOfSchema);
                tempContext.result = new ValidationResult();
                
                validateNodeInContext(value, oneOfSchema, path, tempContext);
                
                if (tempContext.result.isValid) {
                    validCount++;
                } else {
                    oneOfErrors.addAll(tempContext.result.errors);
                }
            }
            
            if (validCount != 1) {
                context.result.addError('Value must match exactly one of the oneOf schemas, but matched ' + validCount, path, 'oneOf');
            }
        }
        
        // not - must NOT satisfy the schema
        if (schema.notSchema != null) {
            ValidationContext tempContext = new ValidationContext(value, schema.notSchema);
            tempContext.result = new ValidationResult();
            
            validateNodeInContext(value, schema.notSchema, path, tempContext);
            
            if (tempContext.result.isValid) {
                context.result.addError('Value should not be valid against the not schema', path, 'not');
            }
        }
    }
    
    /**
     * Validate conditional keywords (if/then/else)
     */
    private void validateConditional(Object value, SchemaNodeModel schema, String path) {
        if (schema.ifCondition == null) {
            return;
        }
        
        // Check if the value satisfies the if condition
        ValidationContext ifContext = new ValidationContext(value, schema.ifCondition);
        ifContext.result = new ValidationResult();
        
        validateNodeInContext(value, schema.ifCondition, path, ifContext);
        
        if (ifContext.result.isValid) {
            // Condition was true, apply then schema
            if (schema.thenSchema != null) {
                validateNode(value, schema.thenSchema, path);
            }
        } else {
            // Condition was false, apply else schema
            if (schema.elseSchema != null) {
                validateNode(value, schema.elseSchema, path);
            }
        }
    }
    
    /**
     * Validate a node within a specific context (for composition validation)
     */
    private void validateNodeInContext(Object value, SchemaNodeModel schema, String path, ValidationContext tempContext) {
        ValidationContext originalContext = this.context;
        this.context = tempContext;
        
        try {
            validateNode(value, schema, path);
        } finally {
            this.context = originalContext;
        }
    }
    
    /**
     * Validate format constraint
     */
    private void validateFormat(String value, String format, String path) {
        Boolean valid = false;
        
        switch on format {
            when 'date' {
                valid = isValidDate(value);
            }
            when 'time' {
                valid = isValidTime(value);
            }
            when 'date-time' {
                valid = isValidDateTime(value);
            }
            when 'email' {
                valid = isValidEmail(value);
            }
            when 'uri' {
                valid = isValidUri(value);
            }
            when 'uuid' {
                valid = isValidUUID(value);
            }
            when 'ipv4' {
                valid = isValidIPv4(value);
            }
            when 'ipv6' {
                valid = isValidIPv6(value);
            }
        }
        
        if (!valid) {
            context.result.addError('Value does not match format: ' + format, path, 'format');
        }
    }
    
    /**
     * Utility methods for format validation
     */
    private Boolean isValidDate(String value) {
        try {
            Date.parse(value);
            return true;
        } catch (Exception e) {
            return value.matches('^\\d{4}-\\d{2}-\\d{2}$');
        }
    }
    
    private Boolean isValidTime(String value) {
        return value.matches('^\\d{2}:\\d{2}:\\d{2}$') || value.matches('^\\d{2}:\\d{2}:\\d{2}\\.\\d+$');
    }
    
    private Boolean isValidDateTime(String value) {
        try {
            DateTime.parseGMT(value);
            return true;
        } catch (Exception e) {
            return value.matches('^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}');
        }
    }
    
    private Boolean isValidEmail(String value) {
        return value.matches('^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$');
    }
    
    private Boolean isValidUri(String value) {
        return value.matches('^https?://.*') || value.matches('^urn:.*');
    }
    
    private Boolean isValidUUID(String value) {
        return value.matches('^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
    }
    
    private Boolean isValidIPv4(String value) {
        String[] parts = value.split('\\\\.');
        if (parts.size() != 4) return false;
        for (String part : parts) {
            try {
                Integer num = Integer.valueOf(part);
                if (num < 0 || num > 255) return false;
            } catch (Exception e) {
                return false;
            }
        }
        return true;
    }
    
    private Boolean isValidIPv6(String value) {
        return value.matches('^(([0-9a-fA-F]{1,4}:){7,7}[0-9a-fA-F]{1,4}|([0-9a-fA-F]{1,4}:){1,7}:|([0-9a-fA-F]{1,4}:){1,6}:[0-9a-fA-F]{1,4})$');
    }
    
    /**
     * Helper methods
     */
    private Boolean validateUniqueItems(List<Object> items) {
        Set<String> seen = new Set<String>();
        for (Object item : items) {
            String itemStr = JSON.serialize(item);
            if (seen.contains(itemStr)) {
                return false;
            }
            seen.add(itemStr);
        }
        return true;
    }
    
    private String getValueType(Object value) {
        if (value == null) return 'null';
        if (value instanceof String) return 'string';
        if (value instanceof Integer) return 'integer';
        if (value instanceof Decimal) return 'number';
        if (value instanceof Boolean) return 'boolean';
        if (value instanceof List<Object>) return 'array';
        if (value instanceof Map<String, Object>) return 'object';
        return 'unknown';
    }
    
    private Boolean isInteger(String value) {
        try {
            Integer.valueOf(value);
            return true;
        } catch (Exception e) {
            return false;
        }
    }
}
