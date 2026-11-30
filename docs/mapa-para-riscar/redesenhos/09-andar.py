"""Rascunho do 1º andar com a escada nova (só desenho)."""
import sys
K=50; C0,R0,C1,R1=3,3,26,20; MX,MY=70,80
X=lambda c: MX+(c-C0)*K; Y=lambda r: MY+(r-R0)*K
W,H=(C1-C0)*K+2*MX,(R1-R0)*K+MY+230
s=['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" font-family="Helvetica"><rect width="100%%" height="100%%" fill="white"/>'%(W,H),
   '<defs><marker id="s" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0 0L10 5L0 10z" fill="#c2185b"/></marker></defs>',
   '<text x="%d" y="34" font-size="26" font-weight="bold">REDESENHO (rascunho) · 1º andar com a escada nova</text>'%MX]
def rect(a,b,c,d,cor,extra=""): s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s" %s/>'%(X(a),Y(b),(c-a)*K,(d-b)*K,cor,extra))
def linha(a,b,c,d,cor="#141414",e=9): s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="%s" stroke-width="%d" stroke-linecap="square"/>'%(X(a),Y(b),X(c),Y(d),cor,e))
def texto(c,r,t,tam=19,fundo="white"):
    w=len(t)*tam*.56+10
    s.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s" opacity=".93"/><text x="%d" y="%d" font-size="%d" text-anchor="middle">%s</text>'%(X(c)-w/2,Y(r)-tam*.85,w,tam*1.4,fundo,X(c),Y(r)+tam*.25,tam,t))
rect(C0,R0,C1,R1,"#ecece6")
rect(4.5,4.5,12.5,11.5,"#d8d3c4"); rect(12.5,4.5,20.5,11.5,"#d8d3c4"); rect(4.5,11.5,20.5,14.5,"#e4dfcf")
rect(13.5,14.5,18.5,19.8,"#f7efd6")
for c in range(C0,C1+1):
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#000" stroke-opacity="%s"/>'%(X(c),Y(R0),X(c),Y(R1),.35 if c%5==0 else .1))
    if c%5==0: s.append('<text x="%d" y="%d" font-size="17" text-anchor="middle">%d</text>'%(X(c),Y(R0)-10,c))
for r in range(R0,R1+1):
    s.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#000" stroke-opacity="%s"/>'%(X(C0),Y(r),X(C1),Y(r),.35 if r%5==0 else .1))
    if r%5==0: s.append('<text x="%d" y="%d" font-size="17" text-anchor="end">%d</text>'%(X(C0)-10,Y(r)+6,r))
# paredes das salas e do corredor (fechado: sem a mureta para a quadra, sem saída para leste)
for a in [(4.5,4.5,20.5,4.5),(4.5,4.5,4.5,14.5),(12.5,4.5,12.5,11.5),(20.5,4.5,20.5,14.5),(4.5,11.5,20.5,11.5),
          (4.5,14.5,13.5,14.5),(18.5,14.5,20.5,14.5),(13.5,14.5,13.5,19.8),(18.5,14.5,18.5,19.8),(13.5,19.8,18.5,19.8),(16,14.5,16,17.6)]:
    linha(*a)
for a in [(7,11.5,9,11.5),(16,11.5,18,11.5)]: linha(*a,cor="#e11919",e=12)
# vão da escada: lance A descendo (lado esquerdo), lance C chegando (lado direito)
for i in range(9):
    y=15.0+i*.3; linha(13.7,y,15.85,y,"#555",3); linha(16.15,y,18.3,y,"#555",3)
s.append('<path d="M %d %d L %d %d" fill="none" stroke="#c2185b" stroke-width="7" marker-end="url(#s)"/>'%(X(17.25),Y(18.6),X(17.25),Y(12.4)))
s.append('<path d="M %d %d L %d %d" fill="none" stroke="#c2185b" stroke-width="5" stroke-dasharray="12 9" marker-end="url(#s)"/>'%(X(14.75),Y(12.4),X(14.75),Y(18.6)))
texto(8.5,8,"3 Enfermagem"); texto(16.5,8,"3 Informática"); texto(16.5,9.2,"BOLSA",15,"#f6d23c"); texto(9,13,"Corredor (fechado)")
texto(16,20.2,"vão da escada (desce para o térreo)",15,"#f6d23c")
def bola(c,r,n): s.append('<circle cx="%d" cy="%d" r="18" fill="#1565c0"/><text x="%d" y="%d" font-size="21" font-weight="bold" fill="white" text-anchor="middle">%d</text>'%(X(c),Y(r),X(c),Y(r)+8,n))
bola(19.2,16,1); bola(17.2,10.6,2); bola(6.8,15.2,3); bola(21.6,13,4)
notas=["1  Escada chega subindo pelo lance da direita (seta cheia) e dá de cara com a porta da 3 Informática.",
       "2  Porta da 3 Informática em frente ao topo da escada.",
       "3  Mureta que dava vista para a quadra: saiu. Parede fechada.",
       "4  Corredor termina aqui: a passagem para o leste (corredor longo) fecha? (confirmar)",
       "   Tracejado: o mesmo vão, descendo pelo outro lance para o térreo."]
for i,n in enumerate(notas): s.append('<text x="%d" y="%d" font-size="20">%s</text>'%(MX,Y(R1)+60+i*27,n))
s.append("</svg>"); open(sys.argv[1],"w",encoding="utf-8").write("".join(s)); print(W,H)
