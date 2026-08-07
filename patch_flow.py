import xml.etree.ElementTree as ET

ET.register_namespace('', "http://soap.sforce.com/2006/04/metadata")
tree = ET.parse('force-app/main/default/flows/Seguimiento_Cotizaciones_Escalable.flow-meta.xml')
root = tree.getroot()
ns = {'ns': 'http://soap.sforce.com/2006/04/metadata'}

days_map = {
    '1': '3',
    '2': '8',
    '3': '18',
    '4': '42',
    '5': '126',
    '6': '252',
    '7': '378'
}

# Find all actionCalls
action_calls = root.findall('ns:actionCalls', ns)
for action_call in action_calls:
    name = action_call.find('ns:name', ns).text
    if name.startswith('Send_Email_'):
        idx = name.split('_')[-1]
        day = days_map.get(idx)
        
        # Add connector
        connector = ET.Element('connector')
        target_ref = ET.Element('targetReference')
        target_ref.text = f'Crear_Tarea_{idx}'
        connector.append(target_ref)
        
        # Insert connector before flowTransactionModel or similar, or just append it before nameSegment
        # Actually in XML, order matters for Flow elements. connector goes after actionType
        # Let's just append it to the actionCall, it usually works or we insert it correctly.
        action_call.insert(3, connector) # After actionType

        # Create recordCreates node
        record_create = ET.Element('recordCreates')
        ET.SubElement(record_create, 'name').text = f'Crear_Tarea_{idx}'
        ET.SubElement(record_create, 'label').text = f'Crear Tarea {idx}'
        
        locX = action_call.find('ns:locationX', ns).text
        locY = str(int(action_call.find('ns:locationY', ns).text) + 108)
        
        ET.SubElement(record_create, 'locationX').text = locX
        ET.SubElement(record_create, 'locationY').text = locY
        
        # Assignments
        # Status
        ia1 = ET.SubElement(record_create, 'inputAssignments')
        ET.SubElement(ia1, 'field').text = 'Status'
        v1 = ET.SubElement(ia1, 'value')
        ET.SubElement(v1, 'stringValue').text = 'Completed'
        
        # Subject
        ia2 = ET.SubElement(record_create, 'inputAssignments')
        ET.SubElement(ia2, 'field').text = 'Subject'
        v2 = ET.SubElement(ia2, 'value')
        ET.SubElement(v2, 'stringValue').text = f'Seguimiento automático enviado - Plantilla Día {day}'
        
        # WhatId
        ia3 = ET.SubElement(record_create, 'inputAssignments')
        ET.SubElement(ia3, 'field').text = 'WhatId'
        v3 = ET.SubElement(ia3, 'value')
        ET.SubElement(v3, 'elementReference').text = '$Record.Id'
        
        # WhoId
        ia4 = ET.SubElement(record_create, 'inputAssignments')
        ET.SubElement(ia4, 'field').text = 'WhoId'
        v4 = ET.SubElement(ia4, 'value')
        ET.SubElement(v4, 'elementReference').text = '$Record.ContactId'
        
        # Object
        ET.SubElement(record_create, 'object').text = 'Task'
        
        root.append(record_create)

tree.write('force-app/main/default/flows/Seguimiento_Cotizaciones_Escalable.flow-meta.xml', xml_declaration=True, encoding='UTF-8')
