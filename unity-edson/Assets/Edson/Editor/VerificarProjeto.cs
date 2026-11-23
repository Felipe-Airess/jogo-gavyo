using System;
using System.IO;
using System.Text;
using Gaviao.Edson;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using UnityEngine.SceneManagement;

namespace Gaviao.Edson.Editor
{
    /// <summary>
    /// Relatório de saúde do projeto depois de trocar de versão do Unity (2022.3 -> 6).
    /// Só lê: abre cada cena de Assets/Edson/Cenas, conta problemas e grava
    /// work/unity-edson/verificacao-projeto.txt (e escreve no Console).
    /// Usa apenas APIs que existem no 2022.3 e no Unity 6.
    /// </summary>
    public static class VerificarProjeto
    {
        private const string Cenas = "Assets/Edson/Cenas";

        [MenuItem("Gavião/Verificar projeto (relatório)")]
        public static void Verificar()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            var r = new StringBuilder();
            r.AppendLine("Gavião — verificação do projeto");
            r.AppendLine("Unity: " + Application.unityVersion);
            r.AppendLine("Sistema: " + SystemInfo.operatingSystem);
            r.AppendLine("Placa: " + SystemInfo.graphicsDeviceName + " (" + SystemInfo.graphicsDeviceType + ")");

            var pipeline = GraphicsSettings.currentRenderPipeline;
            r.AppendLine("Render pipeline ativo: " + (pipeline != null ? pipeline.name + " [" + pipeline.GetType().Name + "]" : "NENHUM (Built-in)"));
            var urp = UnityEditor.PackageManager.PackageInfo.FindForAssembly(typeof(UniversalRenderPipelineAsset).Assembly);
            r.AppendLine("Pacote URP: " + (urp != null ? urp.version : "não encontrado"));

            int problemas = 0;
            if (pipeline == null) { r.AppendLine("PROBLEMA: nenhum URP ativo (Project Settings > Graphics)."); problemas++; }

            foreach (string guid in AssetDatabase.FindAssets("t:Scene", new[] { Cenas }))
            {
                string caminho = AssetDatabase.GUIDToAssetPath(guid);
                Scene cena;
                try { cena = EditorSceneManager.OpenScene(caminho, OpenSceneMode.Single); }
                catch (Exception e) { r.AppendLine("PROBLEMA: não abriu " + caminho + ": " + e.Message); problemas++; continue; }

                int objetos = 0, scriptsFaltando = 0, materiaisNulos = 0, materiaisComErro = 0, luzes = 0, jogadores = 0;
                foreach (GameObject raiz in cena.GetRootGameObjects())
                {
                    foreach (Transform t in raiz.GetComponentsInChildren<Transform>(true))
                    {
                        objetos++;
                        scriptsFaltando += GameObjectUtility.GetMonoBehavioursWithMissingScriptCount(t.gameObject);
                    }
                    foreach (Renderer rd in raiz.GetComponentsInChildren<Renderer>(true))
                    {
                        foreach (Material m in rd.sharedMaterials)
                        {
                            if (m == null) { materiaisNulos++; continue; }
                            if (m.shader == null || m.shader.name == "Hidden/InternalErrorShader" || !m.shader.isSupported) materiaisComErro++;
                        }
                    }
                    luzes += raiz.GetComponentsInChildren<Light>(true).Length;
                    jogadores += raiz.GetComponentsInChildren<EdsonAbertura>(true).Length;
                }
                r.AppendLine("Cena " + Path.GetFileName(caminho) + ": objetos=" + objetos + " luzes=" + luzes + " jogadores=" + jogadores +
                             " scriptsFaltando=" + scriptsFaltando + " materiaisNulos=" + materiaisNulos + " materiaisComErro(rosa)=" + materiaisComErro);
                if (scriptsFaltando > 0 || materiaisComErro > 0) problemas++;
            }

            r.AppendLine(problemas == 0 ? "RESULTADO: nenhum problema encontrado." : "RESULTADO: " + problemas + " cena(s)/item(ns) com problema.");
            string pasta = Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "work", "unity-edson"));
            Directory.CreateDirectory(pasta);
            string arquivo = Path.Combine(pasta, "verificacao-projeto.txt");
            File.WriteAllText(arquivo, r.ToString());
            Debug.Log(r + "\nRelatório salvo em: " + arquivo);
        }
    }
}
