//
//  CatalogoIcones.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation

nonisolated enum CatalogoIcones {
    nonisolated struct Icone: Identifiable, Hashable {
        let simbolo: String
        let palavras: [String]
        let chaves: [String]
        var id: String { simbolo }
        
        init(_ simbolo: String, _ palavras: String...) {
            self.simbolo = simbolo
            self.palavras = palavras
            chaves = ([simbolo] + palavras).map(CatalogoIcones.normalizar)
        }
    }
    
    nonisolated struct Grupo: Identifiable {
        let nome: String
        let icones: [Icone]
        var id: String { nome }
    }
    
    static let grupos: [Grupo] = [
        Grupo(nome: "Moradia", icones: [
            Icone("house", "casa", "moradia", "lar"),
            Icone("building.2", "prédio", "condomínio", "apartamento"),
            Icone("key", "chave", "aluguel"),
            Icone("bed.double", "cama", "quarto", "móveis"),
            Icone("sofa", "sofá", "sala", "móveis"),
            Icone("lightbulb", "lâmpada", "iluminação"),
            Icone("hammer", "reforma", "obra", "conserto"),
            Icone("wrench.and.screwdriver", "manutenção", "ferramentas", "conserto"),
            Icone("paintbrush", "pintura", "reforma"),
            Icone("washer", "lavanderia", "máquina de lavar"),
        ]),
        Grupo(nome: "Alimentação", icones: [
            Icone("fork.knife", "restaurante", "comida", "refeição", "almoço", "jantar"),
            Icone("cup.and.saucer", "café", "cafeteria", "padaria"),
            Icone("mug", "café", "chá"),
            Icone("wineglass", "vinho", "bar", "bebida"),
            Icone("birthday.cake", "bolo", "doce", "festa", "confeitaria"),
            Icone("carrot", "feira", "hortifruti", "verdura"),
            Icone("takeoutbag.and.cup.and.straw", "lanche", "delivery", "fast food", "ifood"),
            Icone("cart", "mercado", "supermercado", "compras"),
            Icone("basket", "cesta", "feira", "mercado"),
        ]),
        Grupo(nome: "Transporte", icones: [
            Icone("car", "carro", "automóvel", "veículo"),
            Icone("fuelpump", "gasolina", "combustível", "posto", "álcool"),
            Icone("steeringwheel", "uber", "táxi", "corrida", "motorista"),
            Icone("bus", "ônibus", "transporte público", "passagem"),
            Icone("tram", "metrô", "bonde", "trem"),
            Icone("train.side.front.car", "trem", "metrô", "cptm"),
            Icone("bicycle", "bicicleta", "bike"),
            Icone("scooter", "patinete"),
            Icone("parkingsign", "estacionamento", "zona azul"),
            Icone("ferry", "barco", "balsa"),
            Icone("figure.walk", "a pé", "caminhada"),
        ]),
        Grupo(nome: "Saúde", icones: [
            Icone("cross.case", "saúde", "plano de saúde", "primeiros socorros"),
            Icone("pills", "remédio", "farmácia", "medicamento", "drogaria"),
            Icone("stethoscope", "médico", "consulta", "clínica"),
            Icone("syringe", "vacina", "exame", "injeção"),
            Icone("bandage", "curativo", "ferimento"),
            Icone("heart", "saúde", "coração", "cuidado"),
            Icone("brain.head.profile", "terapia", "psicólogo", "psiquiatra"),
            Icone("eye", "oftalmologista", "visão", "lente"),
            Icone("dumbbell", "academia", "musculação", "ginástica"),
            Icone("figure.run", "corrida", "exercício", "esporte"),
        ]),
        Grupo(nome: "Educação", icones: [
            Icone("graduationcap", "faculdade", "curso", "educação", "mensalidade"),
            Icone("book", "livro", "leitura"),
            Icone("books.vertical", "livros", "biblioteca", "material escolar"),
            Icone("pencil", "lápis", "material escolar", "papelaria"),
            Icone("backpack", "mochila", "escola"),
            Icone("studentdesk", "escola", "aula", "colégio"),
            Icone("globe", "idiomas", "inglês", "curso online"),
            Icone("newspaper", "jornal", "revista", "assinatura"),
        ]),
        Grupo(nome: "Lazer", icones: [
            Icone("gamecontroller", "jogos", "videogame", "games"),
            Icone("film", "cinema", "filme"),
            Icone("tv", "tv", "streaming", "série", "netflix"),
            Icone("music.note", "música", "show", "spotify"),
            Icone("theatermasks", "teatro", "espetáculo"),
            Icone("ticket", "ingresso", "evento"),
            Icone("soccerball", "futebol", "esporte"),
            Icone("sportscourt", "quadra", "clube", "esporte"),
            Icone("guitars", "instrumento", "aula de música"),
            Icone("camera", "fotografia", "câmera"),
            Icone("paintpalette", "arte", "hobby", "artesanato"),
            Icone("beach.umbrella", "praia", "férias"),
            Icone("tent", "camping", "acampamento"),
        ]),
        Grupo(nome: "Compras", icones: [
            Icone("bag", "compras", "loja", "sacola", "shopping"),
            Icone("gift", "presente", "aniversário", "natal"),
            Icone("tshirt", "roupa", "vestuário", "moda"),
            Icone("handbag", "bolsa", "acessórios"),
            Icone("eyeglasses", "óculos", "ótica"),
            Icone("scissors", "cabeleireiro", "barbearia", "corte"),
            Icone("sparkles", "beleza", "estética", "cosméticos", "manicure"),
            Icone("shippingbox", "encomenda", "entrega", "frete", "correios"),
        ]),
        Grupo(nome: "Contas", icones: [
            Icone("bolt", "luz", "energia", "eletricidade", "conta de luz"),
            Icone("drop", "água", "conta de água", "saneamento"),
            Icone("flame", "gás", "botijão"),
            Icone("wifi", "internet", "wi-fi", "banda larga"),
            Icone("phone", "telefone", "plano", "operadora"),
            Icone("iphone", "celular", "aparelho"),
            Icone("antenna.radiowaves.left.and.right", "tv a cabo", "sinal"),
            Icone("doc.text", "boleto", "documento", "imposto", "iptu", "ipva"),
            Icone("envelope", "correio", "carta"),
            Icone("trash", "lixo", "coleta", "taxa de lixo"),
        ]),
        Grupo(nome: "Finanças", icones: [
            Icone("banknote", "dinheiro", "saque", "espécie"),
            Icone("creditcard", "cartão", "crédito", "fatura"),
            Icone("brazilianrealsign.circle", "real", "pagamento", "dinheiro"),
            Icone("dollarsign.circle", "dólar", "câmbio"),
            Icone("chart.line.uptrend.xyaxis", "investimento", "ações", "rendimento"),
            Icone("chart.pie", "orçamento", "planejamento"),
            Icone("building.columns", "banco", "tarifa bancária", "imposto", "governo"),
            Icone("percent", "juros", "taxa", "desconto"),
            Icone("wallet.pass", "carteira"),
            Icone("lock.shield", "seguro", "proteção"),
        ]),
        Grupo(nome: "Pets", icones: [
            Icone("pawprint", "pet", "animal", "veterinário", "petshop"),
            Icone("dog", "cachorro", "cão", "ração"),
            Icone("cat", "gato", "ração"),
            Icone("bird", "pássaro", "ave"),
            Icone("fish", "peixe", "aquário"),
            Icone("tortoise", "tartaruga", "réptil"),
            Icone("hare", "coelho"),
            Icone("leaf", "plantas", "jardim", "jardinagem"),
        ]),
        Grupo(nome: "Viagem", icones: [
            Icone("airplane", "avião", "voo", "passagem aérea", "viagem"),
            Icone("suitcase", "mala", "bagagem", "viagem"),
            Icone("building", "hotel", "hospedagem", "pousada"),
            Icone("map", "mapa", "roteiro", "passeio"),
            Icone("mappin.and.ellipse", "destino", "local"),
            Icone("globe.americas", "exterior", "viagem internacional"),
            Icone("sun.max", "férias", "verão"),
            Icone("mountain.2", "montanha", "trilha"),
            Icone("binoculars", "turismo", "passeio"),
        ]),
        Grupo(nome: "Família", icones: [
            Icone("person", "pessoal", "eu"),
            Icone("person.2", "casal", "família"),
            Icone("figure.and.child.holdinghands", "filhos", "criança", "creche"),
            Icone("figure.2.and.child.holdinghands", "família"),
            Icone("teddybear", "brinquedo", "bebê", "criança"),
            Icone("hand.raised", "doação", "caridade", "ajuda"),
        ]),
        Grupo(nome: "Outros", icones: [
            Icone("tag", "outros", "geral", "etiqueta"),
            Icone("star", "favorito", "especial"),
            Icone("calendar", "mensalidade", "anual", "agenda"),
            Icone("arrow.triangle.2.circlepath", "recorrente", "assinatura", "renovação"),
            Icone("clock", "hora", "horário"),
            Icone("exclamationmark.triangle", "emergência", "imprevisto"),
            Icone("questionmark.circle", "diversos", "não sei"),
            Icone("ellipsis.circle", "outros", "mais"),
        ]),
    ]
    
    static func buscar(_ texto: String) -> [Icone] {
        let termo = normalizar(texto)
        guard !termo.isEmpty else {
            return []
        }
        
        var vistos = Set<String>()
        
        return grupos.flatMap(\.icones).filter { icone in
            icone.chaves.contains {
                $0.contains(termo)
            } && vistos.insert(icone.simbolo).inserted
        }
    }
    
    private static func normalizar(_ texto: String) -> String {
        texto.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive,
                               .diacriticInsensitive],
                     locale: Locale(identifier: "pt_BR"))
    }
}
