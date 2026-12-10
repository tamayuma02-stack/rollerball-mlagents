using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using Unity.MLAgents;
using Unity.MLAgents.Actuators;
using Unity.MLAgents.Policies;

/// <summary>
/// メニュー「RollerBall/シーンを自動生成」から学習用シーンを構築・保存するエディタ拡張。
/// </summary>
public static class RollerBallSceneBuilder
{
    private const string MaterialsFolder = "Assets/Materials";
    private const string ScenesFolder = "Assets/Scenes";
    private const string ScenePath = "Assets/Scenes/RollerBall.unity";

    [MenuItem("RollerBall/シーンを自動生成")]
    public static void BuildScene()
    {
        if (EditorApplication.isPlaying)
        {
            Debug.LogError("Play モード中はシーンを生成できません。Play を停止してから実行してください。");
            return;
        }

        if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo())
        {
            return;
        }

        if (AssetDatabase.LoadAssetAtPath<SceneAsset>(ScenePath) != null || File.Exists(ScenePath))
        {
            bool overwrite = EditorUtility.DisplayDialog(
                "シーンの上書き確認",
                ScenePath + " は既に存在します。上書きしてもよろしいですか？",
                "上書きする",
                "キャンセル"
            );
            if (!overwrite)
            {
                return;
            }
        }

        EnsureFolder("Assets", "Materials");
        EnsureFolder("Assets", "Scenes");

        var scene = EditorSceneManager.NewScene(NewSceneSetup.DefaultGameObjects, NewSceneMode.Single);

        // カメラ設定（本の指定: Position (0, 4, -10), Rotation (20, 0, 0), Scale (1, 1, 1)）
        var mainCamera = Camera.main;
        if (mainCamera != null)
        {
            mainCamera.transform.position = new Vector3(0f, 4f, -10f);
            mainCamera.transform.rotation = Quaternion.Euler(20f, 0f, 0f);
            mainCamera.transform.localScale = Vector3.one;
        }

        // マテリアル作成（本の指定: Gray(168,168,168), Brown(212,154,33), Blue(0,35,255)）
        var grayMaterial = CreateOrUpdateMaterial(
            MaterialsFolder + "/Gray.mat",
            new Color32(168, 168, 168, 255)
        );
        var brownMaterial = CreateOrUpdateMaterial(
            MaterialsFolder + "/Brown.mat",
            new Color32(212, 154, 33, 255)
        );
        var blueMaterial = CreateOrUpdateMaterial(
            MaterialsFolder + "/Blue.mat",
            new Color32(0, 35, 255, 255)
        );

        // Floor（Plane, Position (0,0,0), Scale (1,1,1), Gray）
        var floor = GameObject.CreatePrimitive(PrimitiveType.Plane);
        floor.name = "Floor";
        floor.transform.position = Vector3.zero;
        floor.transform.rotation = Quaternion.identity;
        floor.transform.localScale = Vector3.one;
        floor.GetComponent<MeshRenderer>().sharedMaterial = grayMaterial;

        // Target（Cube, Position (3,0.5,3), Scale (1,1,1), Brown）
        var target = GameObject.CreatePrimitive(PrimitiveType.Cube);
        target.name = "Target";
        target.transform.position = new Vector3(3f, 0.5f, 3f);
        target.transform.rotation = Quaternion.identity;
        target.transform.localScale = Vector3.one;
        target.GetComponent<MeshRenderer>().sharedMaterial = brownMaterial;

        // RollerAgent（Sphere, Position (0,0.5,0), Scale (1,1,1), Blue）
        var agentObj = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        agentObj.name = "RollerAgent";
        agentObj.transform.position = new Vector3(0f, 0.5f, 0f);
        agentObj.transform.rotation = Quaternion.identity;
        agentObj.transform.localScale = Vector3.one;
        agentObj.GetComponent<MeshRenderer>().sharedMaterial = blueMaterial;

        agentObj.AddComponent<Rigidbody>();

        var rollerAgent = agentObj.AddComponent<RollerAgent>();
        rollerAgent.target = target.transform;
        rollerAgent.MaxStep = 1000;

        // Agent の RequireComponent により既に付いている場合は既存を取得する
        var behaviorParams = agentObj.GetComponent<BehaviorParameters>();
        if (behaviorParams == null)
        {
            behaviorParams = agentObj.AddComponent<BehaviorParameters>();
        }
        behaviorParams.BehaviorName = "RollerBall";
        behaviorParams.BrainParameters.VectorObservationSize = 6;
        behaviorParams.BrainParameters.ActionSpec = ActionSpec.MakeContinuous(2);
        EditorUtility.SetDirty(behaviorParams);

        var decisionRequester = agentObj.GetComponent<DecisionRequester>();
        if (decisionRequester == null)
        {
            decisionRequester = agentObj.AddComponent<DecisionRequester>();
        }
        decisionRequester.DecisionPeriod = 10;
        decisionRequester.TakeActionsBetweenDecisions = true;
        EditorUtility.SetDirty(decisionRequester);

        EditorUtility.SetDirty(rollerAgent);

        if (!EditorSceneManager.SaveScene(scene, ScenePath))
        {
            Debug.LogError("シーンの保存に失敗しました: " + ScenePath);
            return;
        }

        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(ScenePath, true)
        };
        AssetDatabase.SaveAssets();
        AssetDatabase.Refresh();

        Debug.Log("RollerBall シーンを生成しました: " + ScenePath);
    }

    private static void EnsureFolder(string parent, string folderName)
    {
        var fullPath = parent + "/" + folderName;
        if (!AssetDatabase.IsValidFolder(fullPath))
        {
            AssetDatabase.CreateFolder(parent, folderName);
        }
    }

    private static Material CreateOrUpdateMaterial(string assetPath, Color32 color)
    {
        var material = AssetDatabase.LoadAssetAtPath<Material>(assetPath);
        if (material == null)
        {
            var pipeline = GraphicsSettings.currentRenderPipeline;
            var shader = pipeline != null
                ? pipeline.defaultShader
                : Shader.Find("Standard");
            if (shader == null)
            {
                shader = Shader.Find("Sprites/Default");
            }
            material = new Material(shader);
            AssetDatabase.CreateAsset(material, assetPath);
        }

        material.color = color;
        if (material.HasProperty("_BaseColor"))
        {
            material.SetColor("_BaseColor", color);
        }
        EditorUtility.SetDirty(material);
        return material;
    }
}
