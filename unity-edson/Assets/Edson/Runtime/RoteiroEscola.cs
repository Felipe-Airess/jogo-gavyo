using System;
using System.Collections;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Gaviao.Edson
{
    public sealed class RoteiroEscola : MonoBehaviour
    {
        [Serializable]
        public sealed class Porta
        {
            public Transform pivot;
            public Transform folha;
            public Transform giro;
            public string titulo;
            public bool aberta;
            [NonSerialized] public Quaternion destino;
            [NonSerialized] public Quaternion fechada;
            [NonSerialized] public Quaternion abertura;
            [NonSerialized] public Collider colisor;
        }

        private enum Etapa { Tarde, SaidaEdson, Noite, Descida, Encontro, Fuga, Dia, Fim }

        [SerializeField] private Transform escola;
        [SerializeField] private EdsonAbertura miguel;
        [SerializeField] private GameObject edson;
        [SerializeField] private Vector3 frenteEdson;
        [SerializeField] private Porta[] portas;
        [SerializeField] private Light[] luzesNoturnas;
        [SerializeField] private Light sol;
        [SerializeField] private AudioClip portaoSom;
        [SerializeField] private AudioClip correnteSom;
        [SerializeField] private AudioClip trincoSom;
        [SerializeField] private AudioClip muroSom;

        private readonly Dictionary<Transform, Porta> porPivot = new Dictionary<Transform, Porta>();
        private Dictionary<string, Transform> marcas;
        private Etapa etapa;
        private bool usouBanheiro;
        private bool viuBlusa;
        private bool conferiuBlusa;
        private bool hesitou;
        private bool reconheceu;
        private Coroutine vulto;
        private Animator caminhada;
        private AudioSource som;

        public void Configurar(Transform mapa, EdsonAbertura jogador, GameObject ator, Vector3 frente,
            Porta[] folhas, Light[] ambiente, Light direcional, AudioClip grade, AudioClip corrente, AudioClip trinco,
            AudioClip barulho)
        {
            escola = mapa;
            miguel = jogador;
            edson = ator;
            frenteEdson = frente;
            portas = folhas;
            luzesNoturnas = ambiente;
            sol = direcional;
            portaoSom = grade;
            correnteSom = corrente;
            trincoSom = trinco;
            muroSom = barulho;
        }

        private void Start()
        {
            marcas = escola.GetComponentsInChildren<Transform>(true)
                .GroupBy(t => t.name).ToDictionary(g => g.Key, g => g.First());
            caminhada = edson.GetComponent<Animator>();
            som = gameObject.AddComponent<AudioSource>();
            foreach (Porta porta in portas)
            {
                porta.destino = porta.pivot.rotation;
                Vector3 folha = porta.folha.position - porta.pivot.position;
                Vector3 giro = porta.giro.position - porta.pivot.position;
                Quaternion outro = Quaternion.AngleAxis(Vector3.SignedAngle(folha, giro, Vector3.up),
                    Vector3.up) * porta.destino;
                porta.fechada = porta.aberta ? outro : porta.destino;
                porta.abertura = porta.aberta ? porta.destino : outro;
                porta.colisor = porta.pivot.GetComponentInChildren<Collider>();
                if (porta.colisor != null) porta.colisor.isTrigger = porta.aberta;
                porPivot.Add(porta.pivot, porta);
            }
            marcas["PORTAO"].gameObject.SetActive(false);
            edson.SetActive(false);
        }

        public Transform Alvo(Transform atingido)
        {
            for (Transform atual = atingido; atual != null && atual != escola; atual = atual.parent)
                if (porPivot.ContainsKey(atual) || Dica(atual).Length > 0) return atual;
            return null;
        }

        public string Dica(Transform alvo)
        {
            if (alvo == null) return "";
            if (porPivot.TryGetValue(alvo, out Porta porta))
                return (porta.aberta ? "Fechar " : "Abrir ") + porta.titulo;
            switch (alvo.name)
            {
                case "CUSCUZ": return etapa == Etapa.Tarde ? "Comer o cuscuz" : "";
                case "MICTORIO": return etapa == Etapa.Noite && !usouBanheiro ? "Usar o mictório" : "";
                case "BOLSA": return etapa == Etapa.Noite ? "Pegar a bolsa" : "";
                case "PORTAO": return reconheceu && etapa == Etapa.Encontro ? "Pular o portão" : "";
                default: return "";
            }
        }

        public void Interagir(Transform alvo)
        {
            if (porPivot.TryGetValue(alvo, out Porta porta))
            {
                porta.aberta = !porta.aberta;
                porta.destino = porta.aberta ? porta.abertura : porta.fechada;
                if (porta.colisor != null) porta.colisor.isTrigger = true;
                Tocar(trincoSom);
                return;
            }
            if (Dica(alvo).Length == 0) return;
            switch (alvo.name)
            {
                case "CUSCUZ":
                    alvo.gameObject.SetActive(false);
                    StartCoroutine(SaidaDeEdson());
                    break;
                case "MICTORIO":
                    usouBanheiro = true;
                    miguel.Pensar("Miguel olha para os cantos do banheiro.", 3f);
                    break;
                case "BOLSA":
                    alvo.gameObject.SetActive(false);
                    StartCoroutine(PegarBolsa());
                    break;
                case "PORTAO":
                    StartCoroutine(Fugir());
                    break;
            }
        }

        private void Update()
        {
            foreach (Porta porta in portas)
            {
                porta.pivot.rotation = Quaternion.RotateTowards(porta.pivot.rotation, porta.destino, 145f * Time.deltaTime);
                if (!porta.aberta && porta.colisor != null && porta.colisor.isTrigger &&
                    Quaternion.Angle(porta.pivot.rotation, porta.destino) < .15f)
                    porta.colisor.isTrigger = false;
            }
            if (etapa == Etapa.Noite) ObservarBanheiro();
            if (etapa == Etapa.Descida && Perto("RETOMADA", 4f))
            {
                etapa = Etapa.Encontro;
                StartCoroutine(VoltaDeEdson());
            }
            if (etapa == Etapa.Dia && Perto("PORTAO", 3f))
            {
                etapa = Etapa.Fim;
                miguel.Pensar("Edson cumprimenta Miguel como se nada tivesse acontecido.\nEDSON — Fim do capítulo", 60f);
                miguel.Travado = true;
            }
        }

        private void ObservarBanheiro()
        {
            Vector3 alvo = marcas["BLUSA"].position + Vector3.up * 1.3f;
            float distancia = Vector3.Distance(miguel.Olhos.transform.position, alvo);
            if (!viuBlusa && distancia < 9.5f && distancia > 2.6f && Vendo(alvo))
            {
                viuBlusa = true;
                miguel.Pensar("Tem alguém parado no fundo do banheiro?", 3f);
            }
            if (!conferiuBlusa && distancia < 1.7f)
            {
                conferiuBlusa = true;
                miguel.Pensar("É só uma blusa pendurada.", 3f);
            }
            if (usouBanheiro && !hesitou && Perto("HESITACAO", 3f))
            {
                hesitou = true;
                miguel.Pensar("Lá em cima está escuro.", 4f);
                vulto = StartCoroutine(Cruzar("VULTO_INICIO", .9f, "BANHEIRO_PORTA"));
            }
        }

        private IEnumerator SaidaDeEdson()
        {
            etapa = Etapa.SaidaEdson;
            miguel.Pensar("Ainda sobrou cuscuz da merenda.", 3.5f);
            yield return new WaitForSeconds(4f);
            yield return Cruzar("ROTA_0", 1.3f, "ROTA_1", "ROTA_2", "ROTA_3");
            yield return new WaitForSeconds(3f);
            Tocar(portaoSom);
            yield return new WaitForSeconds(.6f);
            Tocar(correnteSom);
            yield return new WaitForSeconds(.8f);
            Tocar(trincoSom);
            yield return new WaitForSeconds(1.5f);
            foreach (Light luz in luzesNoturnas) luz.enabled = false;
            sol.color = new Color(.36f,.49f,.85f);
            sol.intensity = .35f;
            RenderSettings.ambientLight = new Color(.14f,.18f,.28f);
            miguel.Olhos.backgroundColor = new Color(.035f,.064f,.14f);
            etapa = Etapa.Noite;
            miguel.Pensar("Ele apagou as luzes e trancou o portão. Estou preso.", 5f);
        }

        private IEnumerator PegarBolsa()
        {
            if (vulto != null) StopCoroutine(vulto);
            edson.SetActive(false);
            etapa = Etapa.SaidaEdson;
            miguel.Pensar("Sorriso: por que você não veio pro estágio?\nPessoal do estágio: mensagens perdidas da tarde.", 6f);
            yield return new WaitForSeconds(6f);
            AudioSource.PlayClipAtPoint(muroSom, marcas["MURO_BARULHO"].position, .75f);
            miguel.Pensar("Barulho lá embaixo. Alguém pulou o muro da quadra?", 4f);
            etapa = Etapa.Descida;
        }

        private IEnumerator Cruzar(string inicio, float velocidade, params string[] destinos)
        {
            edson.transform.position = marcas[inicio].position;
            edson.SetActive(true);
            caminhada.speed = velocidade / 1.3f;
            foreach (string destino in destinos)
            {
                Vector3 alvo = marcas[destino].position;
                Virar(alvo);
                while ((edson.transform.position - alvo).sqrMagnitude > .00001f)
                {
                    edson.transform.position = Vector3.MoveTowards(edson.transform.position, alvo, velocidade * Time.deltaTime);
                    yield return null;
                }
            }
            edson.SetActive(false);
        }

        private IEnumerator VoltaDeEdson()
        {
            yield return new WaitForSeconds(2.5f);
            yield return Cruzar("BANHEIRO_PORTA", 1.1f, "EDSON_VOLTA", "EDSON_POSTO");
            Virar(marcas["QUADRA"].position);
            edson.SetActive(true);
            caminhada.speed = 0f;
            while (etapa == Etapa.Encontro)
            {
                float d = Vector3.Distance(miguel.transform.position, edson.transform.position);
                if (!reconheceu && d < 4.5f && Vendo(edson.transform.position + Vector3.up * 1.5f))
                {
                    reconheceu = true;
                    marcas["PORTAO"].gameObject.SetActive(true);
                    miguel.Pensar("É o Edson. Ele nunca saiu. Preciso chegar ao portão.", 5f);
                }
                if (d < 1.1f || (d < 3f && !miguel.Agachado) || (d < 9f && miguel.Velocidade > 2.5f))
                {
                    miguel.Travado = true;
                    Virar(miguel.transform.position);
                    miguel.Pensar("O Edson te viu.", 2f);
                    yield return new WaitForSeconds(2f);
                    Vector3 retomada = marcas["RETOMADA"].position;
                    Vector3 rumo = Vector3.ProjectOnPlane(marcas["ESCADA_TERREO"].position - retomada, Vector3.up);
                    miguel.Reposicionar(retomada, rumo.normalized);
                    miguel.Travado = reconheceu = false;
                    marcas["PORTAO"].gameObject.SetActive(false);
                    edson.SetActive(false);
                    etapa = Etapa.Descida;
                }
                yield return null;
            }
        }

        private IEnumerator Fugir()
        {
            etapa = Etapa.Fuga;
            miguel.Travado = true;
            edson.SetActive(false);
            marcas["PORTAO"].gameObject.SetActive(false);
            miguel.Pensar("Miguel pula o portão e corre pra casa.", 4f);
            yield return new WaitForSeconds(4f);
            miguel.Pensar("Em casa, ele manda mensagens. Ninguém acredita.", 5f);
            yield return new WaitForSeconds(5f);
            sol.color = new Color(1f,.95f,.84f);
            sol.intensity = 1.25f;
            RenderSettings.ambientLight = new Color(.49f,.53f,.61f);
            miguel.Olhos.backgroundColor = new Color(.45f,.62f,.77f);
            Vector3 portao = marcas["PORTAO"].position;
            Vector3 dentro = Vector3.ProjectOnPlane(marcas["QUADRA"].position - portao, Vector3.up).normalized;
            miguel.Reposicionar(portao + dentro * 4.8f, -dentro);
            edson.transform.position = portao + dentro * 1.4f;
            Virar(miguel.transform.position);
            edson.SetActive(true);
            caminhada.speed = 0f;
            etapa = Etapa.Dia;
            miguel.Travado = false;
            miguel.Pensar("No dia seguinte, a turma comenta o roubo da noite.", 4f);
        }

        private bool Perto(string nome, float metros) =>
            Vector3.Distance(miguel.transform.position, marcas[nome].position) < metros;

        private bool Vendo(Vector3 alvo)
        {
            Vector3 ponto = miguel.Olhos.WorldToViewportPoint(alvo);
            if (ponto.z < 0 || ponto.x < 0 || ponto.x > 1 || ponto.y < 0 || ponto.y > 1) return false;
            return !Physics.Linecast(miguel.Olhos.transform.position, alvo, ~(1 << miguel.gameObject.layer),
                QueryTriggerInteraction.Ignore);
        }

        private void Virar(Vector3 alvo)
        {
            Vector3 direcao = Vector3.ProjectOnPlane(alvo - edson.transform.position, Vector3.up);
            if (direcao.sqrMagnitude > .001f)
                edson.transform.rotation = Quaternion.FromToRotation(frenteEdson, direcao.normalized);
        }

        private void Tocar(AudioClip clip) => som.PlayOneShot(clip, .7f);
    }
}
