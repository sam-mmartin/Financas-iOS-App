//
//  Juncao.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// Junta os dados deste aparelho com os da nuvem.
///
/// `base` é a cópia da última sincronização deste aparelho, o ponto que os dois
/// lados tinham em comum. É ela que diz quem mudou o quê: o que está na base e
/// sumiu de um lado foi excluído ali; o que não está na base é novo.
nonisolated struct Juncao: Equatable, Sendable {
    nonisolated enum Conflito: Equatable, Sendable {
        /// O mesmo campo mudou nos dois aparelhos: ficou o valor deste.
        case mesmoCampo(String)
        /// Excluído num aparelho e editado no outro: o item ficou.
        case excluidoEEditado(String)
        /// Criado com o mesmo nome nos dois aparelhos: virou um só.
        case repetidoUnido(String)
        /// Duas contas iguais, cada uma com um saldo inicial: ficou o da nuvem.
        case saldosDiferentes(String)
        /// A conta da transferência foi excluída no outro aparelho.
        case transferenciaSemConta(String)
    }
    
    let copia: Backup
    let conflitos: [Conflito]
    
    init(base: Backup?, local: Backup, nuvem: Backup, agora: Date = .now) {
        let local = local.normalizada()
        let nuvem = nuvem.normalizada()
        
        // Um lado inteiro vazio é um banco novo ou recomeçado, não uma pessoa que
        // excluiu tudo. Sem a base, nada é entendido como exclusão, e os dados voltam.
        let base = local.vazia || nuvem.vazia ? nil : base?.normalizada()
        
        var conflitos: [Conflito] = []
        
        let juntada = Backup(
            geradaEm: agora,
            categorias: Self.juntar(base?.categorias, local.categorias, nuvem.categorias, &conflitos),
            contas: Self.juntar(base?.contas, local.contas, nuvem.contas, &conflitos),
            recorrencias: Self.juntar(base?.recorrencias, local.recorrencias, nuvem.recorrencias, &conflitos),
            despesas: Self.juntar(base?.despesas, local.despesas, nuvem.despesas, &conflitos),
            receitas: Self.juntar(base?.receitas, local.receitas, nuvem.receitas, &conflitos),
            transferencias: Self.juntar(base?.transferencias, local.transferencias, nuvem.transferencias, &conflitos))
            .normalizada()
        
        let limpa = juntada.semRepetidosNemOrfaos(
            preferindo: Set(nuvem.categorias.map(\.id) + nuvem.contas.map(\.id)))
        
        copia = limpa.copia.normalizada()
        self.conflitos = conflitos + limpa.avisos
    }
    
    private static func juntar<Registro: RegistroJuntavel>(_ base: [Registro]?,
                                                           _ local: [Registro],
                                                           _ nuvem: [Registro],
                                                           _ conflitos: inout [Conflito]) -> [Registro] {
        let base = porId(base ?? [])
        let daqui = porId(local)
        let deLa = porId(nuvem)
        var juntos: [Registro] = []
        
        for id in Set(daqui.keys).union(deLa.keys) {
            switch (daqui[id], deLa[id]) {
            case (let registro?, let outro?):
                var escolha = Escolha(base: base[id], local: registro, nuvem: outro)
                let junto = Registro.juntar(&escolha)
                juntos.append(junto)
                
                if escolha.houveConflito {
                    conflitos.append(.mesmoCampo(junto.rotulo))
                }
                
            case (let registro?, nil), (nil, let registro?):
                // Só de um lado: novo, se não estava na base; senão, o outro lado o excluiu.
                guard let original = base[id] else {
                    juntos.append(registro)
                    continue
                }
                
                if registro.foiEditado(desde: original) {
                    juntos.append(registro)
                    conflitos.append(.excluidoEEditado(registro.rotulo))
                }
                
            case (nil, nil):
                continue
            }
        }
        
        return juntos
    }
    
    private static func porId<Registro: RegistroJuntavel>(_ registros: [Registro]) -> [UUID: Registro] {
        Dictionary(registros.map { ($0.id, $0) },
                   uniquingKeysWith: { primeiro, _ in primeiro })
    }
}

nonisolated extension Juncao.Conflito {
    var texto: String {
        switch self {
        case .mesmoCampo(let item):
            "A \(item) mudou nos dois aparelhos. Ficou o valor deste."
        case .excluidoEEditado(let item):
            "A \(item) foi excluída num aparelho e editada no outro. Ela foi mantida."
        case .repetidoUnido(let item):
            "A \(item) existia nos dois aparelhos e virou uma só."
        case .saldosDiferentes(let item):
            "A \(item) tinha saldos iniciais diferentes nos aparelhos. Confira o saldo dela."
        case .transferenciaSemConta(let item):
            "A \(item) foi removida, porque uma das contas dela não existe mais."
        }
    }
}
