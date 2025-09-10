#if UNITY_EDITOR
using UnityEditor;
#endif
using UnityEngine;

namespace Golems.Attributes
{
    [CustomPropertyDrawer(typeof(NavMeshMaskAttribute))]
    public class NavMeshMaskDrawer : PropertyDrawer
    {
        // Draw the property inside the given rect
        public override void OnGUI(Rect position, SerializedProperty serializedProperty, GUIContent label)
        {
            EditorGUI.BeginChangeCheck();
            string[] navMeshAreaNames = UnityEngine.AI.NavMesh.GetAreaNames();
            int navMeshArea = serializedProperty.intValue;
            int selectedIndex = -1;
            for (int i = 0; i < navMeshAreaNames.Length; i++)
            {
                if (UnityEngine.AI.NavMesh.GetAreaFromName(navMeshAreaNames[i]) == navMeshArea)
                {
                    selectedIndex = i;
                    break;
                }
            }

            int num = EditorGUI.Popup(position, "Navigation Area", selectedIndex, navMeshAreaNames);
            if (EditorGUI.EndChangeCheck())
            {
                int navMeshAreaFromName = UnityEngine.AI.NavMesh.GetAreaFromName(navMeshAreaNames[num]);
                serializedProperty.intValue = navMeshAreaFromName;
            }
        }
    }
}
