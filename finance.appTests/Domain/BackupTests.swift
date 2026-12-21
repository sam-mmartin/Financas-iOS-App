//
//  BackupTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct BackupTests {
    let mercado = UUID()
    let aluguel = UUID()
    
    private func exemplo() -> Backup {
        Backup(
            geradaEm: dia(2026, 11, 9),
            categorias: [
                .init(id: mercado, nome: "Mercado", icone: "cart", orcamentoMensal: ValorSalvo(d("800"))),
            ],
            recorrencias: [
                .init(id: aluguel, descricao: "Aluguel", valor: ValorSalvo(d("990")), formaPagamento: "pix",
                      diaDoMes: 5, inicio: dia(2026, 11, 5), fim: nil,
                      ultimoMesGerado: dia(2026, 11, 1, hora: 0), categoria: nil),
            ],
            despesas: [
                .init(id: UUID(), descricao: "Mercado, \"Extra\"", valor: ValorSalvo(d("230.50")),
                      data: dia(2026, 11, 3), formaPagamento: "debito", dataPagamento: dia(2026, 11, 3),
                      lembrete: nil, local: Local(latitude: -23.5505, longitude: -46.6333, nome: "Centro"),
                      categoria: mercado, recorrencia: nil),
                .init(id: UUID(), descricao: "Aluguel", valor: ValorSalvo(d("990")),
                      data: dia(2026, 12, 5), formaPagamento: "pix", dataPagamento: nil,
                      lembrete: dia(2026, 12, 4, hora: 9), local: nil,
                      categoria: nil, recorrencia: aluguel),
            ],
            receitas: [
                .init(id: UUID(), descricao: "Salário", valor: ValorSalvo(d("7300")),
                      data: dia(2026, 11, 5), origem: "salario", dataRecebimento: dia(2026, 11, 5)),
            ])
    }
    
    private func texto(_ copia: Backup) throws -> String {
        String(decoding: try Backup.codificar(copia), as: UTF8.self)
    }
    
    // MARK: - Ida e volta
    
    @Test func idaEVoltaDevolveOsMesmosDados() throws {
        let copia = exemplo()
        #expect(try Backup.decodificar(Backup.codificar(copia)) == copia)
    }
    
    @Test func duasExportacoesDosMesmosDadosDaoOMesmoTexto() throws {
        let copia = exemplo()
        #expect(try texto(copia) == texto(copia))
    }
    
    @Test func dinheiroVaiComoTextoEVoltaExato() throws {
        var copia = exemplo()
        copia.despesas[0].valor = ValorSalvo(d("0.1"))
        
        #expect(try texto(copia).contains("\"0.1\""))
        #expect(try Backup.decodificar(Backup.codificar(copia)).despesas[0].valor.decimal == d("0.1"))
    }
    
    @Test func dataComFracaoDeSegundoVoltaIgual() throws {
        var copia = exemplo()
        copia.geradaEm = Date(timeIntervalSince1970: 1_800_000_000.5)
        
        #expect(try Backup.decodificar(Backup.codificar(copia)).geradaEm == copia.geradaEm)
    }
    
    // MARK: - Arquivos recusados
    
    @Test func versaoMaisNovaERecusada() throws {
        var copia = exemplo()
        copia.versao = Backup.versaoAtual + 1
        let dados = try Backup.codificar(copia)
        
        #expect(throws: Backup.Erro.versaoMaisNova(Backup.versaoAtual + 1)) {
            try Backup.decodificar(dados)
        }
    }
    
    @Test func arquivoQueNaoEBackupERecusado() {
        #expect(throws: Backup.Erro.arquivoInvalido) {
            try Backup.decodificar(Data("{\"a\": 1}".utf8))
        }
    }
    
    @Test func valorFormatadoERecusado() throws {
        let original = try texto(exemplo())
        let estragado = original.replacingOccurrences(of: "\"230.5\"", with: "\"R$ 230,50\"")
        #expect(estragado != original)
        
        #expect(throws: Backup.Erro.arquivoInvalido) {
            try Backup.decodificar(Data(estragado.utf8))
        }
    }
    
    /// Mais de duas casas decimais não é um valor que o app grava.
    @Test func valorAlemDosCentavosERecusado() throws {
        let original = try texto(exemplo())
        let estragado = original.replacingOccurrences(of: "\"230.5\"", with: "\"230.505\"")
        #expect(estragado != original)
        
        #expect(throws: Backup.Erro.arquivoInvalido) {
            try Backup.decodificar(Data(estragado.utf8))
        }
    }
    
    @Test func referenciaQuebradaERecusada() {
        var copia = exemplo()
        copia.despesas[0].categoria = UUID()          // categoria que não está no arquivo
        
        #expect(throws: Backup.Erro.self) {
            try copia.validar()
        }
    }
    
    @Test func idRepetidoERecusado() {
        var copia = exemplo()
        copia.categorias.append(copia.categorias[0])
        
        #expect(throws: Backup.Erro.idRepetido("categoria")) {
            try copia.validar()
        }
    }
    
    @Test func copiaVaziaEValida() throws {
        let vazia = Backup(geradaEm: dia(2026, 11, 9))
        #expect(try Backup.decodificar(Backup.codificar(vazia)) == vazia)
    }
    
    @Test func campoInvalidoERecusado() {
        var dia32 = exemplo()
        dia32.recorrencias[0].diaDoMes = 32
        #expect(throws: Backup.Erro.campoInvalido("recorrência “Aluguel”")) {
            try dia32.validar()
        }
        
        var semValor = exemplo()
        semValor.despesas[1].valor = ValorSalvo(0)
        
        var foraDoMapa = exemplo()
        foraDoMapa.despesas[0].local?.latitude = 95
        
        var semDescricao = exemplo()
        semDescricao.receitas[0].descricao = "   "
        
        for copia in [semValor, foraDoMapa, semDescricao] {
            #expect(throws: Backup.Erro.self) {
                try copia.validar()
            }
        }
    }
    
    @Test func recorrenciaComCategoriaForaDoArquivoERecusada() {
        var copia = exemplo()
        copia.recorrencias[0].categoria = UUID()
        
        #expect(throws: Backup.Erro.referenciaQuebrada("recorrência “Aluguel”")) {
            try copia.validar()
        }
    }
    
    @Test func despesaComRecorrenciaForaDoArquivoERecusada() {
        var copia = exemplo()
        copia.despesas[1].recorrencia = UUID()
        
        #expect(throws: Backup.Erro.referenciaQuebrada("despesa “Aluguel”")) {
            try copia.validar()
        }
    }
    
    // MARK: - Contas (versão 2)
    
    let banco = UUID()
    
    /// O exemplo com uma conta, usada pela recorrência, por uma despesa e pela receita.
    private func exemploComContas() -> Backup {
        var copia = exemplo()
        copia.contas = [.init(id: banco, nome: "Banco", tipo: "corrente", saldoInicial: ValorSalvo(d("1500")))]
        copia.recorrencias[0].conta = banco
        copia.despesas[1].conta = banco
        copia.receitas[0].conta = banco
        return copia
    }
    
    @Test func idaEVoltaComContas() throws {
        let copia = exemploComContas()
        #expect(try Backup.decodificar(Backup.codificar(copia)) == copia)
    }
    
    @Test func arquivoNovoSaiNaVersaoAtual() throws {
        #expect(try texto(exemploComContas()).contains("\"versao\" : 3"))
    }
    
    @Test func arquivoDaVersao1ContinuaSendoLido() throws {
        let json = """
        {
          "versao": 1,
          "geradaEm": "2026-11-09T15:00:00.000Z",
          "categorias": [],
          "recorrencias": [],
          "despesas": [
            { "id": "8E1B6C4A-2F3D-4B7E-9A10-1C2D3E4F5A6B", "descricao": "Café", "valor": "8",
              "data": "2026-11-09T15:00:00.000Z", "formaPagamento": "pix" }
          ],
          "receitas": []
        }
        """
        let copia = try Backup.decodificar(Data(json.utf8))
        
        #expect(copia.versao == 1)
        #expect(copia.contas.isEmpty)
        #expect(copia.despesas.first?.conta == nil)
        #expect(copia.despesas.first?.descricao == "Café")
    }
    
    @Test func saldoInicialNegativoOuZeroEhAceito() throws {
        var copia = exemploComContas()
        copia.contas.append(.init(id: UUID(), nome: "Cartão", tipo: "cartaoCredito",
                                  saldoInicial: ValorSalvo(d("-450.30"))))
        copia.contas.append(.init(id: UUID(), nome: "Carteira", tipo: "carteira",
                                  saldoInicial: ValorSalvo(0)))
        
        #expect(try Backup.decodificar(Backup.codificar(copia)) == copia)
    }
    
    @Test func tipoDeContaDesconhecidoPassa() throws {
        var copia = exemploComContas()
        copia.contas[0].tipo = "criptomoeda"
        
        #expect(try Backup.decodificar(Backup.codificar(copia)).contas[0].tipo == "criptomoeda")
    }
    
    @Test func contaRepetidaERecusada() {
        var copia = exemploComContas()
        copia.contas.append(copia.contas[0])
        
        #expect(throws: Backup.Erro.idRepetido("conta")) {
            try copia.validar()
        }
    }
    
    @Test func contaSemNomeERecusada() {
        var copia = exemploComContas()
        copia.contas[0].nome = "   "
        
        #expect(throws: Backup.Erro.self) {
            try copia.validar()
        }
    }
    
    @Test func lancamentoComContaForaDoArquivoERecusado() {
        var despesa = exemploComContas()
        despesa.despesas[1].conta = UUID()
        #expect(throws: Backup.Erro.referenciaQuebrada("despesa “Aluguel”")) {
            try despesa.validar()
        }
        
        var receita = exemploComContas()
        receita.receitas[0].conta = UUID()
        #expect(throws: Backup.Erro.referenciaQuebrada("receita “Salário”")) {
            try receita.validar()
        }
        
        var recorrencia = exemploComContas()
        recorrencia.recorrencias[0].conta = UUID()
        #expect(throws: Backup.Erro.referenciaQuebrada("recorrência “Aluguel”")) {
            try recorrencia.validar()
        }
    }
    
    // MARK: - Transferências (versão 3)
    
    let poupanca = UUID()
    
    private func exemploComTransferencia() -> Backup {
        var copia = exemploComContas()
        copia.contas.append(.init(id: poupanca, nome: "Poupança", tipo: "poupanca", saldoInicial: ValorSalvo(0)))
        copia.transferencias = [.init(id: UUID(), data: dia(2026, 11, 10), valor: ValorSalvo(d("500")),
                                      origem: banco, destino: poupanca, observacao: "Reserva")]
        return copia
    }
    
    private func erro(_ copia: Backup) -> Backup.Erro? {
        do {
            try copia.validar()
            return nil
        } catch {
            return error as? Backup.Erro
        }
    }
    
    @Test func idaEVoltaComTransferencias() throws {
        let copia = exemploComTransferencia()
        #expect(try Backup.decodificar(Backup.codificar(copia)) == copia)
    }
    
    @Test func arquivoDaVersao2ContinuaSendoLidoSemTransferencias() throws {
        let json = """
        {
          "versao": 2,
          "geradaEm": "2026-11-09T15:00:00.000Z",
          "categorias": [],
          "contas": [
            { "id": "8E1B6C4A-2F3D-4B7E-9A10-1C2D3E4F5A6B", "nome": "Banco", "tipo": "corrente", "saldoInicial": "100" }
          ],
          "recorrencias": [],
          "despesas": [],
          "receitas": []
        }
        """
        let copia = try Backup.decodificar(Data(json.utf8))
        
        #expect(copia.versao == 2)
        #expect(copia.contas.count == 1)
        #expect(copia.transferencias.isEmpty)
    }
    
    @Test func transferenciaComContaForaDoArquivoERecusada() throws {
        var copia = exemploComTransferencia()
        copia.transferencias[0].destino = UUID()
        
        guard case .referenciaQuebrada(let item) = erro(copia) else {
            Issue.record("Deveria ser referência quebrada")
            return
        }
        #expect(item.hasPrefix("transferência"))
    }
    
    @Test func transferenciaDaContaParaElaMesmaERecusada() throws {
        var copia = exemploComTransferencia()
        copia.transferencias[0].destino = banco
        
        guard case .campoInvalido = erro(copia) else {
            Issue.record("Deveria ser campo inválido")
            return
        }
    }
    
    @Test(arguments: ["0", "-5"])
    func transferenciaSemValorPositivoERecusada(valor: String) throws {
        var copia = exemploComTransferencia()
        copia.transferencias[0].valor = ValorSalvo(d(valor))
        
        guard case .campoInvalido = erro(copia) else {
            Issue.record("Deveria ser campo inválido")
            return
        }
    }
    
    @Test func transferenciaRepetidaERecusada() {
        var copia = exemploComTransferencia()
        copia.transferencias.append(copia.transferencias[0])
        
        #expect(erro(copia) == .idRepetido("transferência"))
    }
}
