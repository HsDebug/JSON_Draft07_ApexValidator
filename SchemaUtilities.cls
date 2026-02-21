/**
 * Utility class for JSON and schema operations
 */
public class SchemaUtilities {
    
    /**
     * Convert a string value to the appropriate type based on schema
     */
    public static Object coerceToType(Object value, SchemaNodeModel schema) {
        if (value == null) {
            return null;
        }
        
        if (schema.nodeType == 'string') {
            return String.valueOf(value);
        } else if (schema.nodeType == 'integer') {
            if (value instanceof Integer) {
                return value;
            }
            try {
                return Integer.valueOf(String.valueOf(value));
            } catch (Exception e) {
                return null;
            }
        } else if (schema.nodeType == 'number') {
            if (value instanceof Decimal) {
                return value;
            }
            try {
                return Decimal.valueOf(String.valueOf(value));
            } catch (Exception e) {
                return null;
            }
        } else if (schema.nodeType == 'boolean') {
            if (value instanceof Boolean) {
                return value;
            }
            String strVal = String.valueOf(value).toLowerCase();
            return strVal == 'true' || strVal == '1' || strVal == 'yes';
        }
        
        return value;
    }
    
    /**
     * Merge two JSON objects (shallow merge)
     */
    public static Map<String, Object> mergeObjects(Map<String, Object> obj1, Map<String, Object> obj2) {
        Map<String, Object> result = new Map<String, Object>(obj1);
        if (obj2 != null) {
            for (String key : obj2.keySet()) {
                result.put(key, obj2.get(key));
            }
        }
        return result;
    }
    
    /**
     * Deep merge two JSON objects
     */
    public static Map<String, Object> deepMergeObjects(Map<String, Object> obj1, Map<String, Object> obj2) {
        Map<String, Object> result = new Map<String, Object>(obj1);
        
        if (obj2 == null) {
            return result;
        }
        
        for (String key : obj2.keySet()) {
            if (result.containsKey(key)) {
                Object val1 = result.get(key);
                Object val2 = obj2.get(key);
                
                if (val1 instanceof Map<String, Object> && val2 instanceof Map<String, Object>) {
                    result.put(key, deepMergeObjects((Map<String, Object>) val1, (Map<String, Object>) val2));
                } else {
                    result.put(key, val2);
                }
            } else {
                result.put(key, obj2.get(key));
            }
        }
        
        return result;
    }
    
    /**
     * Get value from object using JSON path like "properties.name" or "user.address.street"
     */
    public static Object getValueByPath(Object obj, String path) {
        String[] parts = path.split('\\.');
        Object current = obj;
        
        for (String part : parts) {
            if (current == null) {
                return null;
            }
            
            if (current instanceof Map<String, Object>) {
                current = ((Map<String, Object>) current).get(part);
            } else {
                return null;
            }
        }
        
        return current;
    }
    
    /**
     * Set value in object using JSON path
     */
    public static void setValueByPath(Map<String, Object> obj, String path, Object value) {
        String[] parts = path.split('\\.');
        Object current = obj;
        
        for (Integer i = 0; i < parts.size() - 1; i++) {
            String part = parts[i];
            
            if (!((Map<String, Object>) current).containsKey(part)) {
                ((Map<String, Object>) current).put(part, new Map<String, Object>());
            }
            
            current = ((Map<String, Object>) current).get(part);
            
            if (!(current instanceof Map<String, Object>)) {
                return;
            }
        }
        
        if (current instanceof Map<String, Object>) {
            ((Map<String, Object>) current).put(parts[parts.size() - 1], value);
        }
    }
    
    /**
     * Check if an object matches a pattern (regex)
     */
    public static Boolean matchesPattern(String value, String pattern) {
        try {
            return value.matches(pattern);
        } catch (Exception e) {
            return false;
        }
    }
    
    /**
     * Compare two objects for equality (including deep comparison)
     */
    public static Boolean deepEquals(Object obj1, Object obj2) {
        if (obj1 == null && obj2 == null) {
            return true;
        }
        if (obj1 == null || obj2 == null) {
            return false;
        }
        
        String json1 = JSON.serialize(obj1);
        String json2 = JSON.serialize(obj2);
        
        return json1.equals(json2);
    }
    
    /**
     * Clone a schema node (shallow clone)
     */
    public static SchemaNodeModel cloneNode(SchemaNodeModel node) {
        SchemaNodeModel clone = new SchemaNodeModel();
        
        clone.nodeName = node.nodeName;
        clone.nodeType = node.nodeType;
        clone.dataFormat = node.dataFormat;
        clone.description = node.description;
        clone.defaultValue = node.defaultValue;
        clone.required = node.required;
        clone.pattern = node.pattern;
        clone.minLength = node.minLength;
        clone.maxLength = node.maxLength;
        clone.minimum = node.minimum;
        clone.maximum = node.maximum;
        clone.minItems = node.minItems;
        clone.maxItems = node.maxItems;
        clone.uniqueItems = node.uniqueItems;
        clone.constValue = node.constValue;
        clone.enumValues = new List<Object>(node.enumValues);
        clone.additionalProperties = node.additionalProperties;
        clone.refPath = node.refPath;
        clone.sobjectFieldName = node.sobjectFieldName;
        clone.sobjectName = node.sobjectName;
        clone.isRelationship = node.isRelationship;
        clone.jsonPath = node.jsonPath;
        clone.depth = node.depth;
        
        return clone;
    }
    
    /**
     * Get all paths in a schema node
     */
    public static List<String> getAllPaths(SchemaNodeModel node) {
        List<String> paths = new List<String>();
        collectPaths(node, node.jsonPath != null ? node.jsonPath : '#', paths);
        return paths;
    }
    
    private static void collectPaths(SchemaNodeModel node, String currentPath, List<String> paths) {
        if (node == null) {
            return;
        }
        
        paths.add(currentPath);
        
        if (node.properties != null) {
            for (String propName : node.properties.keySet()) {
                collectPaths(node.properties.get(propName), currentPath + '.' + propName, paths);
            }
        }
        
        if (node.itemSchema != null) {
            collectPaths(node.itemSchema, currentPath + '[]', paths);
        }
        
        for (SchemaNodeModel child : node.childNodes) {
            collectPaths(child, currentPath, paths);
        }
    }
    
    /**
     * Validate pattern syntax
     */
    public static Boolean isValidRegex(String pattern) {
        try {
            ''.matches(pattern);
            return true;
        } catch (Exception e) {
            return false;
        }
    }
    
    /**
     * Get all enum values for a node
     */
    public static List<Object> getAllEnumValues(SchemaNodeModel node) {
        return node.enumValues;
    }
    
    /**
     * Convert schema to human-readable format
     */
    public static String nodeToString(SchemaNodeModel node) {
        String result = 'SchemaNode[\n';
        result += '  name: ' + node.nodeName + '\n';
        result += '  type: ' + node.nodeType + '\n';
        
        if (node.description != null) {
            result += '  description: ' + node.description + '\n';
        }
        
        if (node.required) {
            result += '  required: true\n';
        }
        
        if (node.pattern != null) {
            result += '  pattern: ' + node.pattern + '\n';
        }
        
        if (node.minimum != null) {
            result += '  minimum: ' + node.minimum + '\n';
        }
        
        if (node.maximum != null) {
            result += '  maximum: ' + node.maximum + '\n';
        }
        
        if (!node.enumValues.isEmpty()) {
            result += '  enum: [' + String.join(node.enumValues, ', ') + ']\n';
        }
        
        result += ']\n';
        
        return result;
    }
}

/**
 * Format validator utility
 */
public class FormatValidator {
    
    public static Boolean validate(String value, String format) {
        if (format == null || format.isEmpty()) {
            return true;
        }
        
        switch on format {
            when 'date' {
                return isValidDate(value);
            }
            when 'time' {
                return isValidTime(value);
            }
            when 'date-time' {
                return isValidDateTime(value);
            }
            when 'email' {
                return isValidEmail(value);
            }
            when 'uri', 'url' {
                return isValidUri(value);
            }
            when 'uuid' {
                return isValidUUID(value);
            }
            when 'ipv4' {
                return isValidIPv4(value);
            }
            when 'ipv6' {
                return isValidIPv6(value);
            }
            when 'hostname' {
                return isValidHostname(value);
            }
            when 'json-pointer' {
                return isValidJsonPointer(value);
            }
        }
        
        return true;
    }
    
    private static Boolean isValidDate(String value) {
        try {
            Date.parse(value);
            return true;
        } catch (Exception e) {
            return value.matches('^\\d{4}-\\d{2}-\\d{2}$');
        }
    }
    
    private static Boolean isValidTime(String value) {
        return value.matches('^\\d{2}:\\d{2}:\\d{2}(\\.\\d+)?$');
    }
    
    private static Boolean isValidDateTime(String value) {
        try {
            DateTime.parseGMT(value);
            return true;
        } catch (Exception e) {
            return value.matches('^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}');
        }
    }
    
    private static Boolean isValidEmail(String value) {
        return value.matches('^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$');
    }
    
    private static Boolean isValidUri(String value) {
        return value.matches('^(https?|ftp)://.*') || value.matches('^urn:.*');
    }
    
    private static Boolean isValidUUID(String value) {
        return value.matches('^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
    }
    
    private static Boolean isValidIPv4(String value) {
        String[] parts = value.split('\\.');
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
    
    private static Boolean isValidIPv6(String value) {
        return value.matches('^(([0-9a-fA-F]{1,4}:){7,7}[0-9a-fA-F]{1,4}|([0-9a-fA-F]{1,4}:){1,7}:|([0-9a-fA-F]{1,4}:){1,6}:[0-9a-fA-F]{1,4})$');
    }
    
    private static Boolean isValidHostname(String value) {
        return value.matches('^([a-zA-Z0-9]|[a-zA-Z0-9][a-zA-Z0-9\\-]{0,61}[a-zA-Z0-9])(\\.([a-zA-Z0-9]|[a-zA-Z0-9][a-zA-Z0-9\\-]{0,61}[a-zA-Z0-9]))*$');
    }
    
    private static Boolean isValidJsonPointer(String value) {
        return value.startsWith('/') || value == '';
    }
}

/**
 * Schema comparison and diff utility
 */
public class SchemaDiff {
    
    public static Map<String, Object> compareSchemas(SchemaNodeModel schema1, SchemaNodeModel schema2) {
        Map<String, Object> differences = new Map<String, Object>();
        
        List<String> diffs = new List<String>();
        
        if (schema1.nodeType != schema2.nodeType) {
            diffs.add('Type: ' + schema1.nodeType + ' -> ' + schema2.nodeType);
        }
        
        if (schema1.minLength != schema2.minLength) {
            diffs.add('MinLength: ' + schema1.minLength + ' -> ' + schema2.minLength);
        }
        
        if (schema1.maxLength != schema2.maxLength) {
            diffs.add('MaxLength: ' + schema1.maxLength + ' -> ' + schema2.maxLength);
        }
        
        if (schema1.minimum != schema2.minimum) {
            diffs.add('Minimum: ' + schema1.minimum + ' -> ' + schema2.minimum);
        }
        
        if (schema1.maximum != schema2.maximum) {
            diffs.add('Maximum: ' + schema1.maximum + ' -> ' + schema2.maximum);
        }
        
        differences.put('propertyName', schema1.nodeName);
        differences.put('differences', diffs);
        
        return differences;
    }
}
