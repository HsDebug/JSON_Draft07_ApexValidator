/**
 * Parses JSON Schema (Draft 7) and creates a hierarchical node structure
 * This is the "Node Constructor" - the heart of the system
 */
public class JsonSchemaParser {
    private Map<String, SchemaNodeModel> definitionsCache;
    private Integer maxDepth = 20;
    private Set<String> processingRefs = new Set<String>();
    
    public JsonSchemaParser() {
        this.definitionsCache = new Map<String, SchemaNodeModel>();
    }
    
    /**
     * Parse a JSON schema string and return the root node
     */
    public SchemaNodeModel parseSchema(String jsonSchemaString) {
        try {
            Map<String, Object> schemaMap = (Map<String, Object>) JSON.deserializeUntyped(jsonSchemaString);
            return parseSchemaObject(schemaMap, '#', 0);
        } catch (Exception e) {
            throw new SchemaParseException('Failed to parse JSON schema: ' + e.getMessage());
        }
    }
    
    /**
     * Parse a JSON schema object and return the corresponding node
     */
    public SchemaNodeModel parseSchemaObject(Map<String, Object> schemaMap, String path, Integer depth) {
        if (depth > maxDepth) {
            throw new SchemaParseException('Maximum schema depth exceeded at path: ' + path);
        }
        
        SchemaNodeModel node = new SchemaNodeModel();
        node.jsonPath = path;
        node.depth = depth;
        
        // Handle $ref first - if present, it takes precedence (mostly)
        if (schemaMap.containsKey('$ref')) {
            String refPath = (String) schemaMap.get('$ref');
            node.refPath = refPath;
            
            // Prevent circular references
            if (!processingRefs.contains(refPath)) {
                processingRefs.add(refPath);
                SchemaNodeModel resolvedRef = resolveReference(refPath, schemaMap);
                if (resolvedRef != null) {
                    node.resolvedRef = resolvedRef;
                }
                processingRefs.remove(refPath);
            }
            
            // Copy properties from $ref if this isn't a pure reference
            if (schemaMap.size() > 1) {
                copySchemaProperties(schemaMap, node);
            }
            
            return node;
        }
        
        // Extract type
        Object typeObj = schemaMap.get('type');
        if (typeObj instanceof String) {
            node.nodeType = (String) typeObj;
        } else if (typeObj instanceof List<Object>) {
            List<Object> types = (List<Object>) typeObj;
            if (!types.isEmpty()) {
                node.nodeType = (String) types.get(0);
            }
        }
        
        // Extract basic properties
        node.description = (String) schemaMap.get('description');
        node.dataFormat = (String) schemaMap.get('format');
        node.defaultValue = (Object) schemaMap.get('default') != null ? String.valueOf(schemaMap.get('default')) : null;
        
        // Extract const
        if (schemaMap.containsKey('const')) {
            node.constValue = schemaMap.get('const');
        }
        
        // Extract enum
        if (schemaMap.containsKey('enum')) {
            List<Object> enumList = (List<Object>) schemaMap.get('enum');
            if (enumList != null) {
                node.enumValues = new List<Object>(enumList);
            }
        }
        
        // Extract string constraints
        if (schemaMap.containsKey('pattern')) {
            node.pattern = (String) schemaMap.get('pattern');
        }
        if (schemaMap.containsKey('minLength')) {
            Object val = schemaMap.get('minLength');
            node.minLength = val instanceof Integer ? (Integer) val : Integer.valueOf(String.valueOf(val));
        }
        if (schemaMap.containsKey('maxLength')) {
            Object val = schemaMap.get('maxLength');
            node.maxLength = val instanceof Integer ? (Integer) val : Integer.valueOf(String.valueOf(val));
        }
        
        // Extract numeric constraints
        if (schemaMap.containsKey('minimum')) {
            Object val = schemaMap.get('minimum');
            node.minimum = val instanceof Decimal ? (Decimal) val : Decimal.valueOf(String.valueOf(val));
        }
        if (schemaMap.containsKey('maximum')) {
            Object val = schemaMap.get('maximum');
            node.maximum = val instanceof Decimal ? (Decimal) val : Decimal.valueOf(String.valueOf(val));
        }
        if (schemaMap.containsKey('exclusiveMinimum')) {
            if (schemaMap.get('exclusiveMinimum') instanceof Boolean) {
                // Draft 7 style
                Object val = schemaMap.get('exclusiveMinimum');
                if (val instanceof Decimal) {
                    node.minimum = (Decimal) val;
                }
            }
        }
        if (schemaMap.containsKey('exclusiveMaximum')) {
            if (schemaMap.get('exclusiveMaximum') instanceof Boolean) {
                // Draft 7 style
                Object val = schemaMap.get('exclusiveMaximum');
                if (val instanceof Decimal) {
                    node.maximum = (Decimal) val;
                }
            }
        }
        
        // Extract array constraints
        if (schemaMap.containsKey('minItems')) {
            Object val = schemaMap.get('minItems');
            node.minItems = val instanceof Integer ? (Integer) val : Integer.valueOf(String.valueOf(val));
        }
        if (schemaMap.containsKey('maxItems')) {
            Object val = schemaMap.get('maxItems');
            node.maxItems = val instanceof Integer ? (Integer) val : Integer.valueOf(String.valueOf(val));
        }
        if (schemaMap.containsKey('uniqueItems')) {
            node.uniqueItems = (Boolean) schemaMap.get('uniqueItems');
        }
        
        // Extract items (for arrays)
        if (schemaMap.containsKey('items')) {
            Object itemsObj = schemaMap.get('items');
            if (itemsObj instanceof Map<String, Object>) {
                node.itemSchema = parseSchemaObject((Map<String, Object>) itemsObj, path + '.items', depth + 1);
            }
        }
        
        // Extract properties (for objects)
        if (schemaMap.containsKey('properties')) {
            Map<String, Object> propertiesMap = (Map<String, Object>) schemaMap.get('properties');
            for (String propName : propertiesMap.keySet()) {
                Object propValue = propertiesMap.get(propName);
                if (propValue instanceof Map<String, Object>) {
                    SchemaNodeModel propNode = parseSchemaObject((Map<String, Object>) propValue, path + '.properties.' + propName, depth + 1);
                    propNode.nodeName = propName;
                    propNode.parentNode = node;
                    node.properties.put(propName, propNode);
                    node.childNodes.add(propNode);
                }
            }
        }
        
        // Extract required
        if (schemaMap.containsKey('required')) {
            List<Object> requiredList = (List<Object>) schemaMap.get('required');
            if (requiredList != null) {
                for (Object req : requiredList) {
                    node.requiredProperties.add((String) req);
                }
            }
        }
        
        // Extract patternProperties
        if (schemaMap.containsKey('patternProperties')) {
            Map<String, Object> patternPropsMap = (Map<String, Object>) schemaMap.get('patternProperties');
            for (String pattern : patternPropsMap.keySet()) {
                Object propValue = patternPropsMap.get(pattern);
                if (propValue instanceof Map<String, Object>) {
                    SchemaNodeModel patternNode = parseSchemaObject((Map<String, Object>) propValue, path + '.patternProperties.' + pattern, depth + 1);
                    patternNode.parentNode = node;
                    node.patternProperties.put(pattern, 'pattern');
                    node.childNodes.add(patternNode);
                }
            }
        }
        
        // Extract additionalProperties
        if (schemaMap.containsKey('additionalProperties')) {
            Object addPropObj = schemaMap.get('additionalProperties');
            if (addPropObj instanceof Boolean) {
                node.additionalProperties = (Boolean) addPropObj;
            } else if (addPropObj instanceof Map<String, Object>) {
                SchemaNodeModel addPropNode = parseSchemaObject((Map<String, Object>) addPropObj, path + '.additionalProperties', depth + 1);
                addPropNode.parentNode = node;
                node.childNodes.add(addPropNode);
            }
        }
        
        // Extract composition keywords
        
        // allOf
        if (schemaMap.containsKey('allOf')) {
            List<Object> allOfList = (List<Object>) schemaMap.get('allOf');
            if (allOfList != null) {
                Integer index = 0;
                for (Object allOfItem : allOfList) {
                    if (allOfItem instanceof Map<String, Object>) {
                        SchemaNodeModel allOfNode = parseSchemaObject((Map<String, Object>) allOfItem, path + '.allOf[' + index + ']', depth + 1);
                        allOfNode.parentNode = node;
                        node.allOfSchemas.add(allOfNode);
                        index++;
                    }
                }
            }
        }
        
        // anyOf
        if (schemaMap.containsKey('anyOf')) {
            List<Object> anyOfList = (List<Object>) schemaMap.get('anyOf');
            if (anyOfList != null) {
                Integer index = 0;
                for (Object anyOfItem : anyOfList) {
                    if (anyOfItem instanceof Map<String, Object>) {
                        SchemaNodeModel anyOfNode = parseSchemaObject((Map<String, Object>) anyOfItem, path + '.anyOf[' + index + ']', depth + 1);
                        anyOfNode.parentNode = node;
                        node.anyOfSchemas.add(anyOfNode);
                        index++;
                    }
                }
            }
        }
        
        // oneOf
        if (schemaMap.containsKey('oneOf')) {
            List<Object> oneOfList = (List<Object>) schemaMap.get('oneOf');
            if (oneOfList != null) {
                Integer index = 0;
                for (Object oneOfItem : oneOfList) {
                    if (oneOfItem instanceof Map<String, Object>) {
                        SchemaNodeModel oneOfNode = parseSchemaObject((Map<String, Object>) oneOfItem, path + '.oneOf[' + index + ']', depth + 1);
                        oneOfNode.parentNode = node;
                        node.oneOfSchemas.add(oneOfNode);
                        index++;
                    }
                }
            }
        }
        
        // not
        if (schemaMap.containsKey('not')) {
            Object notObj = schemaMap.get('not');
            if (notObj instanceof Map<String, Object>) {
                node.notSchema = parseSchemaObject((Map<String, Object>) notObj, path + '.not', depth + 1);
                node.notSchema.parentNode = node;
            }
        }
        
        // if/then/else
        if (schemaMap.containsKey('if')) {
            Object ifObj = schemaMap.get('if');
            if (ifObj instanceof Map<String, Object>) {
                node.ifCondition = parseSchemaObject((Map<String, Object>) ifObj, path + '.if', depth + 1);
            }
        }
        if (schemaMap.containsKey('then')) {
            Object thenObj = schemaMap.get('then');
            if (thenObj instanceof Map<String, Object>) {
                node.thenSchema = parseSchemaObject((Map<String, Object>) thenObj, path + '.then', depth + 1);
            }
        }
        if (schemaMap.containsKey('else')) {
            Object elseObj = schemaMap.get('else');
            if (elseObj instanceof Map<String, Object>) {
                node.elseSchema = parseSchemaObject((Map<String, Object>) elseObj, path + '.else', depth + 1);
            }
        }
        
        return node;
    }
    
    /**
     * Resolve a $ref reference path
     */
    private SchemaNodeModel resolveReference(String refPath, Map<String, Object> rootSchema) {
        if (refPath.startsWith('#/')) {
            String[] parts = refPath.substring(2).split('/');
            Object current = rootSchema;
            
            for (String part : parts) {
                if (current instanceof Map<String, Object>) {
                    current = ((Map<String, Object>) current).get(part);
                } else {
                    return null;
                }
            }
            
            if (current instanceof Map<String, Object>) {
                return parseSchemaObject((Map<String, Object>) current, refPath, 0);
            }
        }
        
        return null;
    }
    
    /**
     * Copy relevant schema properties from schemaMap to node
     */
    private void copySchemaProperties(Map<String, Object> schemaMap, SchemaNodeModel node) {
        // Copy relevant non-$ref properties
        if (schemaMap.containsKey('type')) {
            Object typeObj = schemaMap.get('type');
            if (typeObj instanceof String) {
                node.nodeType = (String) typeObj;
            }
        }
        
        if (schemaMap.containsKey('enum')) {
            List<Object> enumList = (List<Object>) schemaMap.get('enum');
            if (enumList != null) {
                node.enumValues = new List<Object>(enumList);
            }
        }
    }
    
    public class SchemaParseException extends Exception {}
}
