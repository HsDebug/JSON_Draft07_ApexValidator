/**
 * Payload Generator (The Data Whisperer)
 * Generates JSON payloads based on parsed schema and SObject field mappings
 */
public class DataPayloadGenerator {
    private SchemaNodeModel rootSchema;
    private Map<String, SObjectDescribe> objectDescribes = new Map<String, SObjectDescribe>();
    private Map<String, String> fieldTypeMappings = new Map<String, String>();
    private Integer defaultStringLength = 50;
    private Boolean useRandomData = false;
    
    public DataPayloadGenerator(SchemaNodeModel schema) {
        this.rootSchema = schema;
    }
    
    /**
     * Generate sample data that conforms to the schema
     */
    public Object generateSampleData() {
        return generateValue(rootSchema);
    }
    
    /**
     * Generate data from Salesforce using SOQL (with SObject mapping)
     */
    public Object generateFromSalesforce(String sobjectName, Map<String, String> fieldMappings) {
        try {
            String query = buildDynamicSOQL(sobjectName, fieldMappings);
            List<SObject> records = Database.query(query);
            
            if (records.isEmpty()) {
                return generateSampleData();
            }
            
            return transformSOQLResultToJSON(records.get(0), rootSchema, fieldMappings);
        } catch (Exception e) {
            throw new PayloadGenerationException('Failed to generate payload from Salesforce: ' + e.getMessage());
        }
    }
    
    /**
     * Generate multiple records from Salesforce
     */
    public List<Object> generateMultipleFromSalesforce(String sobjectName, Map<String, String> fieldMappings, Integer limits) {
        try {
            String query = buildDynamicSOQL(sobjectName, fieldMappings);
            if (limits > 0) {
                query += ' LIMIT ' + limits;
            }
            
            List<SObject> records = Database.query(query);
            List<Object> results = new List<Object>();
            
            for (SObject record : records) {
                results.add(transformSOQLResultToJSON(record, rootSchema, fieldMappings));
            }
            
            return results;
        } catch (Exception e) {
            throw new PayloadGenerationException('Failed to generate multiple payloads: ' + e.getMessage());
        }
    }
    
    /**
     * Build dynamic SOQL query based on schema field mappings
     */
    private String buildDynamicSOQL(String sobjectName, Map<String, String> fieldMappings) {
        Set<String> fields = new Set<String>();
        fields.add('Id');
        
        // Extract fields from mappings
        for (String schemaField : fieldMappings.keySet()) {
            String sobjectField = fieldMappings.get(schemaField);
            if (sobjectField != null && !sobjectField.isEmpty()) {
                fields.add(sobjectField);
            }
        }
        
        // Extract fields recursively from schema
        extractFieldsFromSchema(rootSchema, fields, fieldMappings);
        
        String queryFields = String.join(new List<String>(fields), ', ');
        return 'SELECT ' + queryFields + ' FROM ' + sobjectName;
    }
    
    /**
     * Recursively extract fields from schema
     */
    private void extractFieldsFromSchema(SchemaNodeModel node, Set<String> fields, Map<String, String> mappings) {
        if (node == null) {
            return;
        }
        
        if (node.properties != null) {
            for (String propName : node.properties.keySet()) {
                if (mappings.containsKey(propName)) {
                    String field = mappings.get(propName);
                    if (field != null) {
                        fields.add(field);
                    }
                }
            }
        }
    }
    
    /**
     * Transform SOQL result (SObject) to JSON based on schema
     */
    private Object transformSOQLResultToJSON(SObject record, SchemaNodeModel schema, Map<String, String> fieldMappings) {
        if (schema.nodeType == 'object') {
            Map<String, Object> result = new Map<String, Object>();
            
            for (String propName : schema.properties.keySet()) {
                if (fieldMappings.containsKey(propName)) {
                    String sobjectField = fieldMappings.get(propName);
                    try {
                        Object value = record.get(sobjectField);
                        SchemaNodeModel propSchema = schema.properties.get(propName);
                        result.put(propName, transformValue(value, propSchema));
                    } catch (Exception e) {
                        throw new PayloadGenerationException('Failed to extract field ' + sobjectField + ': ' + e.getMessage());
                    }
                }
            }
            
            return result;
        }
        
        return null;
    }
    
    /**
     * Transform a value according to schema definition
     */
    private Object transformValue(Object value, SchemaNodeModel schema) {
        if (value == null) {
            return null;
        }
        
        if (schema.nodeType == 'string') {
            return String.valueOf(value);
        } else if (schema.nodeType == 'number') {
            return Decimal.valueOf(String.valueOf(value));
        } else if (schema.nodeType == 'integer') {
            if (value instanceof Integer) {
                return value;
            }
            return Integer.valueOf(String.valueOf(value));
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
     * Generate a value according to schema constraints
     */
    public Object generateValue(SchemaNodeModel schema) {
        if (schema == null) {
            return null;
        }
        
        // If there's a const, use it
        if (schema.constValue != null) {
            return schema.constValue;
        }
        
        // If there are enums, pick randomly
        if (!schema.enumValues.isEmpty()) {
            Integer index = Math.mod(Math.abs(System.hashCode()), schema.enumValues.size());
            return schema.enumValues.get(index);
        }
        
        // Generate based on type
        switch on schema.nodeType {
            when 'string' {
                return generateString(schema);
            }
            when 'number' {
                return generateNumber(schema);
            }
            when 'integer' {
                return generateInteger(schema);
            }
            when 'boolean' {
                return true;
            }
            when 'array' {
                return generateArray(schema);
            }
            when 'object' {
                return generateObject(schema);
            }
            when 'null' {
                return null;
            }
        }
        
        return null;
    }
    
    /**
     * Generate string value
     */
    private String generateString(SchemaNodeModel schema) {
        String value;
        
        if (schema.dataFormat == 'date') {
            value = String.valueOf(Date.today());
        } else if (schema.dataFormat == 'date-time') {
            value = DateTime.now().format('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
        } else if (schema.dataFormat == 'time') {
            value = DateTime.now().format('HH:mm:ss');
        } else if (schema.dataFormat == 'email') {
            value = 'user@example.com';
        } else if (schema.dataFormat == 'uri') {
            value = 'https://example.com';
        } else if (schema.dataFormat == 'uuid') {
            value = generateUUID();
        } else {
            value = 'sample_string';
        }
        
        // Respect length constraints
        if (schema.minLength != null && value.length() < schema.minLength) {
            value = value.padRight(schema.minLength, 'x');
        }
        if (schema.maxLength != null && value.length() > schema.maxLength) {
            value = value.substring(0, schema.maxLength);
        }
        
        return value;
    }
    
    /**
     * Generate number value
     */
    private Decimal generateNumber(SchemaNodeModel schema) {
        Decimal value;
        
        if (schema.minimum != null) {
            value = schema.minimum + 0.5;
        } else if (schema.maximum != null) {
            value = schema.maximum - 0.5;
        } else {
            value = 42.0;
        }
        
        // Ensure it fits constraints
        if (schema.maximum != null && value > schema.maximum) {
            value = schema.maximum - 1;
        }
        
        return value;
    }
    
    /**
     * Generate integer value
     */
    private Integer generateInteger(SchemaNodeModel schema) {
        Integer value;
        
        if (schema.minimum != null) {
            value = Integer.valueOf(schema.minimum.intValue()) + 1;
        } else if (schema.maximum != null) {
            value = Integer.valueOf(schema.maximum.intValue()) - 1;
        } else {
            value = 42;
        }
        
        // Ensure it fits constraints
        if (schema.maximum != null && value > schema.maximum.intValue()) {
            value = Integer.valueOf(schema.maximum.intValue()) - 1;
        }
        
        return value;
    }
    
    /**
     * Generate array value
     */
    private List<Object> generateArray(SchemaNodeModel schema) {
        List<Object> array = new List<Object>();
        
        Integer itemCount = 1;
        if (schema.minItems != null) {
            itemCount = Math.max(itemCount, schema.minItems);
        }
        if (schema.maxItems != null) {
            itemCount = Math.min(itemCount, schema.maxItems);
        }
        
        for (Integer i = 0; i < itemCount; i++) {
            if (schema.itemSchema != null) {
                array.add(generateValue(schema.itemSchema));
            }
        }
        
        return array;
    }
    
    /**
     * Generate object value
     */
    private Map<String, Object> generateObject(SchemaNodeModel schema) {
        Map<String, Object> obj = new Map<String, Object>();
        
        // Add required properties
        for (String required : schema.requiredProperties) {
            if (schema.properties.containsKey(required)) {
                obj.put(required, generateValue(schema.properties.get(required)));
            }
        }
        
        // Add all properties (optional as well)
        for (String propName : schema.properties.keySet()) {
            if (!obj.containsKey(propName)) {
                obj.put(propName, generateValue(schema.properties.get(propName)));
            }
        }
        
        return obj;
    }
    
    /**
     * Generate a UUID string
     */
    private String generateUUID() {
        String result = '';
        for (Integer i = 0; i < 32; i++) {
            Integer randomIndex = Math.mod(Math.abs(System.hashCode()), 16);
            result += '0123456789abcdef'.substring(randomIndex, randomIndex + 1);
        }
        return result.substring(0, 8) + '-' + result.substring(8, 12) + '-' + result.substring(12, 16) + '-' + 
               result.substring(16, 20) + '-' + result.substring(20, 32);
    }
    
    public class PayloadGenerationException extends Exception {}
}
