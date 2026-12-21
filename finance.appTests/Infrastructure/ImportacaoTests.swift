//
//  ImportacaoTests.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ImportacaoTests {
    let fuso = TimeZone(identifier: "America/Sao_Paulo")!
    
    private func despesasCSV(_ linhas: String) -> [(nome: String, texto: String)] {
        [("d.csv", "descricao,valor,data,forma_pagamento,data_pagamento\r\n" + linhas)]
    }
    
    private func despesasComLocal(_ linha: String) -> [(nome: String, texto: String)] {
        [("d.csv", "descricao,valor,data,forma_pagamento,latitude,longitude,local\r\n" + linha)]
    }
    
    private func receitasCSV(_ linhas: String) -> [(nome: String, texto: String)] {
        [("r.csv", "descricao,valor,data,origem,data_recebimento\r\n" + linhas)]
    }
    
    // MARK: - Ida e volta
    
    @Test func exportarImportarEExportarDaOMesmoTexto() throws {
        let origem = try Banco.emMemoria()
        let mercado = Categoria(nome: "Mercado")
        origem.mainContext.insert(mercado)
        
        let compra = Despesa(descricao: "Mercado, \"Extra\"", valor: d("230.50"),
                             data: dia(2026, 3, 31, hora: 23, minuto: 30),
                             formaPagamento: .debito, dataPagamento: dia(2026, 4, 2),
                             categoria: mercado)
        compra.local = Local(latitude: -23.5505, longitude: -46.6333, nome: "Mercado, centro")
        origem.mainContext.insert(compra)
        
        origem.mainContext.insert(Despesa(descricao: "Farmácia", valor: d("45"),
                                          data: dia(2026, 3, 10), formaPagamento: .pix))
        origem.mainContext.insert(Receita(descricao: "Salário", valor: d("7300"),
                                          data: dia(2026, 3, 5), origem: .salario,
                                          dataRecebimento: dia(2026, 3, 5)))
        origem.mainContext.insert(Receita(descricao: "Freela", valor: d("800"),
                                          data: dia(2026, 3, 20), origem: .freelance))
        try origem.mainContext.save()
        
        let porData = [SortDescriptor(\Despesa.data)]
        let receitasPorData = [SortDescriptor(\Receita.data)]
        let arquivos = [
            (nome: "despesas.csv", texto: CSV.despesas(try origem.mainContext.fetch(FetchDescriptor(sortBy: porData)), fuso: fuso)),
            (nome: "receitas.csv", texto: CSV.receitas(try origem.mainContext.fetch(FetchDescriptor(sortBy: receitasPorData)), fuso: fuso)),
        ]
        
        let destino = try Banco.emMemoria()
        let total = try Importacao.gravar(try Importacao.ler(arquivos, fuso: fuso), em: destino.mainContext)
        #expect(total.despesas == 2)
        #expect(total.receitas == 2)
        
        #expect(CSV.despesas(try destino.mainContext.fetch(FetchDescriptor(sortBy: porData)), fuso: fuso) == arquivos[0].texto)
        #expect(CSV.receitas(try destino.mainContext.fetch(FetchDescriptor(sortBy: receitasPorData)), fuso: fuso) == arquivos[1].texto)
    }
    
    // MARK: - Colunas e valores
    
    @Test func colunasEmOutraOrdemEExtrasSaoAceitas() throws {
        let texto = "valor,observacao,descricao,data,forma_pagamento\r\n10.5,xyz,Café,2026-03-01,pix\r\n"
        let despesa = try #require(try Importacao.ler([("d.csv", texto)], fuso: fuso).despesas.first)
        #expect(despesa.descricao == "Café")
        #expect(despesa.valor == d("10.5"))
        #expect(despesa.dataPagamento == nil)
        #expect(despesa.categoria == nil)
        #expect(despesa.local == nil)
    }
    
    @Test func formaDesconhecidaViraOutro() throws {
        let lote = try Importacao.ler(despesasCSV("Café,10,2026-03-01,cheque,\r\n"), fuso: fuso)
        #expect(lote.despesas.first?.formaPagamento == .outro)
    }
    
    @Test(arguments: ["12abc", "12,50", "", "R$ 10", "0", "-5", "10.005", "0.001"])
    func valorInvalido(texto: String) {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 2, coluna: "valor", texto: texto)) {
            try Importacao.ler(despesasCSV("Café,\(CSV.campo(texto)),2026-03-01,pix,\r\n"), fuso: fuso)
        }
    }
    
    /// Uma ou duas casas continuam valendo.
    @Test(arguments: [("10", "10"), ("10.5", "10.5"), ("10.05", "10.05")])
    func valorComAteDuasCasasEAceito(texto: String, esperado: String) throws {
        let despesa = try #require(try Importacao.ler(despesasCSV("Café,\(texto),2026-03-01,pix,\r\n"), fuso: fuso).despesas.first)
        #expect(despesa.valor == d(esperado))
    }
    
    @Test(arguments: ["01/03/2026", "2026-02-30", "2026-3-1"])
    func dataInvalida(texto: String) {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 2, coluna: "data", texto: texto)) {
            try Importacao.ler(despesasCSV("Café,10,\(texto),pix,\r\n"), fuso: fuso)
        }
    }
    
    @Test func faltaColuna() {
        #expect(throws: Importacao.Erro.colunaFaltando(arquivo: "d.csv", coluna: "valor")) {
            try Importacao.ler([("d.csv", "descricao,data,forma_pagamento\r\n")], fuso: fuso)
        }
    }
    
    @Test func arquivoDesconhecido() {
        #expect(throws: Importacao.Erro.arquivoDesconhecido("x.csv")) {
            try Importacao.ler([("x.csv", "a,b\r\n1,2\r\n")], fuso: fuso)
        }
    }
    
    // MARK: - Categoria
    
    @Test func categoriasSaoCriadasPeloNomeSemRepetir() throws {
        let texto = "descricao,valor,data,forma_pagamento,categoria\r\n"
        + "A,1,2026-03-01,pix,Mercado\r\nB,2,2026-03-02,pix,Mercado\r\nC,3,2026-03-03,pix,\r\n"
        let container = try Banco.emMemoria()
        try Importacao.gravar(try Importacao.ler([("d.csv", texto)], fuso: fuso), em: container.mainContext)
        
        let categorias = try container.mainContext.fetch(FetchDescriptor<Categoria>())
        #expect(categorias.map(\.nome) == ["Mercado"])
        #expect(categorias.first?.despesas?.count == 2)
    }
    
    @Test func categoriaExistenteEhReaproveitada() throws {
        let container = try Banco.emMemoria()
        let existente = Categoria(nome: "Mercado", icone: "cart", orcamentoMensal: d("800"))
        container.mainContext.insert(existente)
        try container.mainContext.save()
        
        let texto = "descricao,valor,data,forma_pagamento,categoria\r\nA,1,2026-03-01,pix,Mercado\r\n"
        try Importacao.gravar(try Importacao.ler([("d.csv", texto)], fuso: fuso), em: container.mainContext)
        
        let categorias = try container.mainContext.fetch(FetchDescriptor<Categoria>())
        #expect(categorias.count == 1)
        #expect(categorias.first?.orcamentoMensal == d("800"))
    }
    
    // MARK: - Local
    
    @Test func localCompletoEhLido() throws {
        let lote = try Importacao.ler(despesasComLocal("Café,8,2026-11-04,pix,-23.5505,-46.6333,Padaria\r\n"), fuso: fuso)
        #expect(lote.despesas.first?.local == Local(latitude: -23.5505, longitude: -46.6333, nome: "Padaria"))
    }
    
    @Test func localPelaMetadeEhInvalido() {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 2, coluna: "longitude", texto: "")) {
            try Importacao.ler(despesasComLocal("Café,8,2026-11-04,pix,-23.5,,\r\n"), fuso: fuso)
        }
    }
    
    @Test func latitudeForaDaFaixaEhInvalida() {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 2, coluna: "latitude", texto: "95")) {
            try Importacao.ler(despesasComLocal("Café,8,2026-11-04,pix,95,-46.6,\r\n"), fuso: fuso)
        }
    }
    
    // MARK: - Banco e receitas
    
    @Test func soImportaNoBancoVazio() throws {
        let container = try Banco.emMemoria()
        container.mainContext.insert(Receita(descricao: "Salário", valor: d("10"),
                                             data: dia(2026, 3, 5), origem: .salario))
        try container.mainContext.save()
        
        #expect(throws: Importacao.Erro.bancoNaoVazio) {
            try Importacao.gravar(Importacao.Lote(), em: container.mainContext)
        }
    }
    
    @Test func arquivoSemColunaDeRecebimentoContaComoRecebida() throws {
        let texto = "descricao,valor,data,origem\r\nSalário,7300,2026-03-05,salario\r\n"
        let receita = try #require(try Importacao.ler([("r.csv", texto)], fuso: fuso).receitas.first)
        #expect(receita.dataRecebimento == dia(2026, 3, 5))
    }
    
    @Test func recebimentoVazioFicaAReceber() throws {
        let texto = "descricao,valor,data,origem,data_recebimento\r\nFreela,800,2026-03-20,freelance,\r\n"
        let receita = try #require(try Importacao.ler([("r.csv", texto)], fuso: fuso).receitas.first)
        #expect(receita.dataRecebimento == nil)
    }
    
    @Test func arquivoQueNaoEUTF8TemErroProprio() {
        let latin1 = Data([0x43, 0x61, 0x66, 0xE9])
        
        #expect(throws: Importacao.Erro.codificacao(arquivo: "d.csv")) {
            try Importacao.texto(de: latin1, arquivo: "d.csv")
        }
    }
    
    @Test func arquivoUTF8ViraTexto() throws {
        #expect(try Importacao.texto(de: Data("Café".utf8), arquivo: "d.csv") == "Café")
    }
    
    @Test func linhaDoErroEhADoArquivoMesmoComQuebraEntreAspas() {
        let texto = "descricao,valor,data,forma_pagamento\r\n"
        + "\"Café\r\nda manhã\",8,2026-03-01,pix\r\n"
        + "Pão,abc,2026-03-02,pix\r\n"
        
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 4, coluna: "valor", texto: "abc")) {
            try Importacao.ler([("d.csv", texto)], fuso: fuso)
        }
    }
    
    @Test func doisArquivosDeDespesasSaoRecusados() {
        let texto = "descricao,valor,data,forma_pagamento\r\nCafé,8,2026-03-01,pix\r\n"
        
        #expect(throws: Importacao.Erro.arquivoRepetido("b.csv")) {
            try Importacao.ler([("a.csv", texto), ("b.csv", texto)], fuso: fuso)
        }
    }
    
    // MARK: - Descrição
    
    @Test(arguments: ["", "   ", " \t "])
    func despesaSemTextoNaDescricaoERecusada(descricao: String) {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 2, coluna: "descricao", texto: descricao)) {
            try Importacao.ler(despesasCSV("\(descricao),10,2026-03-01,pix,\r\n"), fuso: fuso)
        }
    }
    
    @Test(arguments: ["", "   ", " \t "])
    func receitaSemTextoNaDescricaoERecusada(descricao: String) {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "r.csv", linha: 2, coluna: "descricao", texto: descricao)) {
            try Importacao.ler(receitasCSV("\(descricao),100,2026-03-05,salario,2026-03-05\r\n"), fuso: fuso)
        }
    }
    
    @Test func descricaoChegaSemEspacosNasPontas() throws {
        let despesa = try #require(try Importacao.ler(despesasCSV("  Café  ,10,2026-03-01,pix,\r\n"), fuso: fuso).despesas.first)
        let receita = try #require(try Importacao.ler(receitasCSV("  Salário  ,100,2026-03-05,salario,2026-03-05\r\n"), fuso: fuso).receitas.first)
        
        #expect(despesa.descricao == "Café")
        #expect(receita.descricao == "Salário")
    }
    
    // MARK: - Excel em português
    
    private func despesasExcel(_ linhas: String) -> [(nome: String, texto: String)] {
        [("d.csv", "descricao;valor;data;forma_pagamento;data_pagamento\r\n" + linhas)]
    }
    
    @Test(arguments: [("230", "230"), ("230,5", "230.5"), ("230,50", "230.50"),
                      ("1234,56", "1234.56"), ("1.234,56", "1234.56"),
                      ("R$ 1.234,56", "1234.56"), ("R$\u{00A0}9,90", "9.90"),
                      ("230.50", "230.50")])
    func valorBrasileiroEhAceito(texto: String, esperado: String) throws {
        let despesa = try #require(try Importacao.ler(despesasExcel("Café;\(texto);03/11/2026;pix;\r\n"),
                                                      fuso: fuso).despesas.first)
        #expect(despesa.valor == d(esperado))
    }
    
    /// Ambíguo: no arquivo com ";", o ponto com três dígitos depois é milhar.
    @Test func pontoComTresDigitosEhMilhar() throws {
        let despesa = try #require(try Importacao.ler(despesasExcel("Sofá;1.500;03/11/2026;pix;\r\n"),
                                                      fuso: fuso).despesas.first)
        #expect(despesa.valor == d("1500"))
    }
    
    @Test(arguments: ["12,505", "0", "0,00", "1.23,4", "-5", "abc", ""])
    func valorBrasileiroInvalido(texto: String) {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 2, coluna: "valor", texto: texto)) {
            try Importacao.ler(despesasExcel("Café;\(texto);03/11/2026;pix;\r\n"), fuso: fuso)
        }
    }
    
    @Test(arguments: ["03/11/2026", "3/11/2026", "2026-11-03"])
    func dataBrasileiraEhAceita(texto: String) throws {
        let despesa = try #require(try Importacao.ler(despesasExcel("Café;8;\(texto);pix;\(texto)\r\n"),
                                                      fuso: fuso).despesas.first)
        #expect(despesa.data == dia(2026, 11, 3))
        #expect(despesa.dataPagamento == dia(2026, 11, 3))
    }
    
    @Test func dataInexistenteContinuaInvalida() {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 2, coluna: "data", texto: "31/02/2026")) {
            try Importacao.ler(despesasExcel("Café;8;31/02/2026;pix;\r\n"), fuso: fuso)
        }
    }
    
    /// No arquivo com vírgula, só o formato do app vale.
    @Test func dataBrasileiraNaoValeNoArquivoDoApp() {
        #expect(throws: Importacao.Erro.valorInvalido(arquivo: "d.csv", linha: 2, coluna: "data", texto: "03/11/2026")) {
            try Importacao.ler(despesasCSV("Café,8,03/11/2026,pix,\r\n"), fuso: fuso)
        }
    }
    
    @Test func coordenadaComVirgulaDecimal() throws {
        let texto = "descricao;valor;data;forma_pagamento;latitude;longitude;local\r\n"
            + "Café;8;03/11/2026;pix;-23,5505;-46,6333;Padaria\r\n"
        let despesa = try #require(try Importacao.ler([("d.csv", texto)], fuso: fuso).despesas.first)
        
        #expect(despesa.local == Local(latitude: -23.5505, longitude: -46.6333, nome: "Padaria"))
    }
    
    @Test func receitasDoExcel() throws {
        let texto = "descricao;valor;data;origem;data_recebimento\r\n"
            + "Salário;7.300,00;05/11/2026;salario;05/11/2026\r\n"
            + "Freela;800;20/11/2026;freelance;\r\n"
        let receitas = try Importacao.ler([("r.csv", texto)], fuso: fuso).receitas
        
        #expect(receitas.map(\.valor) == [d("7300"), d("800")])
        #expect(receitas.map(\.dataRecebimento) == [dia(2026, 11, 5), nil])
    }
    
    // MARK: - Mensagens
    
    @Test func valorInvalidoExplicaOFormato() {
        let texto = Importacao.Erro
            .valorInvalido(arquivo: "d.csv", linha: 4, coluna: "valor", texto: "R$ abc")
            .localizedDescription
        
        #expect(texto.hasPrefix("d.csv, linha 4: “R$ abc” não é válido na coluna “valor”."))
        #expect(texto.contains("230,50"))
    }
    
    @Test func campoVazioDizQueEstaVazio() {
        let texto = Importacao.Erro
            .valorInvalido(arquivo: "d.csv", linha: 2, coluna: "longitude", texto: "")
            .localizedDescription
        
        #expect(texto.hasPrefix("d.csv, linha 2: a coluna “longitude” está vazia."))
        #expect(texto.contains("juntas"))
    }
    
    @Test func descricaoVaziaNaoRepeteADica() {
        let texto = Importacao.Erro
            .valorInvalido(arquivo: "d.csv", linha: 2, coluna: "descricao", texto: "   ")
            .localizedDescription
        
        #expect(texto == "d.csv, linha 2: a coluna “descricao” está vazia.")
    }
    
    @Test func dataInvalidaMostraOsDoisFormatos() {
        let texto = Importacao.Erro
            .valorInvalido(arquivo: "d.csv", linha: 3, coluna: "data_pagamento", texto: "ontem")
            .localizedDescription
        
        #expect(texto.contains("2026-11-03"))
        #expect(texto.contains("03/11/2026"))
    }
    
    @Test func arquivoDesconhecidoDizQuaisColunasProcurar() {
        let texto = Importacao.Erro.arquivoDesconhecido("x.csv").localizedDescription
        
        #expect(texto.contains("forma_pagamento"))
        #expect(texto.contains("origem"))
    }
    
    @Test func codificacaoExplicaComoSalvar() {
        let texto = Importacao.Erro.codificacao(arquivo: "d.csv").localizedDescription
        
        #expect(texto.contains("CSV UTF-8"))
        #expect(texto.contains("Numbers"))
    }
    
    @Test func idaEVoltaComTextosQueParecemFormula() throws {
        let origem = try Banco.emMemoria()
        let contexto = origem.mainContext
        let extras = Categoria(nome: "+Extras")
        contexto.insert(extras)
        
        let desconto = Despesa(descricao: "-desconto", valor: d("10"), data: dia(2026, 3, 1),
                               formaPagamento: .pix, categoria: extras)
        desconto.local = Local(latitude: -23.55, longitude: -46.63, nome: "=Centro")
        contexto.insert(desconto)
        contexto.insert(Despesa(descricao: "'=x", valor: d("5"), data: dia(2026, 3, 2), formaPagamento: .pix))
        contexto.insert(Receita(descricao: "@freela", valor: d("100"), data: dia(2026, 3, 5), origem: .freelance))
        try contexto.save()
        
        let porData = [SortDescriptor(\Despesa.data)]
        let arquivos = [
            (nome: "despesas.csv", texto: CSV.despesas(try contexto.fetch(FetchDescriptor(sortBy: porData)), fuso: fuso)),
            (nome: "receitas.csv", texto: CSV.receitas(try contexto.fetch(FetchDescriptor<Receita>()), fuso: fuso)),
        ]
        let lote = try Importacao.ler(arquivos, fuso: fuso)
        
        #expect(lote.despesas.map(\.descricao) == ["-desconto", "'=x"])
        #expect(lote.despesas.first?.categoria == "+Extras")
        #expect(lote.despesas.first?.local?.nome == "=Centro")
        #expect(lote.despesas.first?.local?.latitude == -23.55)
        #expect(lote.receitas.map(\.descricao) == ["@freela"])
    }
    
    // MARK: - Conta
    
    @Test func exportarImportarEExportarComContasDaOMesmoTexto() throws {
        let origem = try Banco.emMemoria()
        let contexto = origem.mainContext
        let corrente = Conta(nome: "Nubank", tipo: .corrente)
        let cartao = Conta(nome: "Nubank", tipo: .poupanca)
        contexto.insert(corrente)
        contexto.insert(cartao)
        
        Despesa.registrar(descricao: "Mercado", valor: d("230.50"), data: dia(2026, 3, 1), forma: .credito,
                          dataPagamento: dia(2026, 3, 1), conta: cartao, em: contexto)
        Despesa.registrar(descricao: "Luz", valor: d("120"), data: dia(2026, 3, 2), forma: .boleto,
                          conta: corrente, em: contexto)
        Despesa.registrar(descricao: "Café", valor: d("8"), data: dia(2026, 3, 3), forma: .dinheiro,
                          em: contexto)                                          // sem conta
        let salario = Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 3, 5),
                              origem: .salario, dataRecebimento: dia(2026, 3, 5))
        salario.conta = corrente
        contexto.insert(salario)
        try contexto.save()
        
        let porData = [SortDescriptor(\Despesa.data)]
        let arquivos = [
            (nome: "despesas.csv", texto: CSV.despesas(try contexto.fetch(FetchDescriptor(sortBy: porData)), fuso: fuso)),
            (nome: "receitas.csv", texto: CSV.receitas(try contexto.fetch(FetchDescriptor<Receita>()), fuso: fuso)),
        ]
        
        let destino = try Banco.emMemoria()
        try Importacao.gravar(try Importacao.ler(arquivos, fuso: fuso), em: destino.mainContext)
        
        #expect(CSV.despesas(try destino.mainContext.fetch(FetchDescriptor(sortBy: porData)), fuso: fuso) == arquivos[0].texto)
        #expect(CSV.receitas(try destino.mainContext.fetch(FetchDescriptor<Receita>()), fuso: fuso) == arquivos[1].texto)
        #expect(try destino.mainContext.fetchCount(FetchDescriptor<Conta>()) == 2)   // corrente e cartão
    }
    
    @Test func semTipoProcuraPeloNome() throws {
        let container = try Banco.emMemoria()
        let existente = Conta(nome: "Nubank", tipo: .poupanca, saldoInicial: d("-300"))
        container.mainContext.insert(existente)
        try container.mainContext.save()
        
        let texto = "descricao,valor,data,forma_pagamento,conta\r\nMercado,50,2026-03-01,credito,nubank\r\n"
        try Importacao.gravar(try Importacao.ler([("d.csv", texto)], fuso: fuso), em: container.mainContext)
        
        let despesa = try #require(try container.mainContext.fetch(FetchDescriptor<Despesa>()).first)
        #expect(despesa.conta === existente)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Conta>()) == 1)
    }
    
    @Test func semTipoECriadaComoContaCorrente() throws {
        let container = try Banco.emMemoria()
        let texto = "descricao,valor,data,forma_pagamento,conta\r\nA,1,2026-03-01,pix,Banco\r\nB,2,2026-03-02,pix,banco\r\n"
        
        try Importacao.gravar(try Importacao.ler([("d.csv", texto)], fuso: fuso), em: container.mainContext)
        
        let contas = try container.mainContext.fetch(FetchDescriptor<Conta>())
        #expect(contas.count == 1)                                  // criada uma vez só
        #expect(contas.first?.nome == "Banco")                      // vale a primeira grafia
        #expect(contas.first?.tipo == .corrente)
        #expect(contas.first?.saldoInicial == 0)
    }
    
    @Test func comTipoDistingueContasDeMesmoNome() throws {
        let container = try Banco.emMemoria()
        let texto = "descricao,valor,data,forma_pagamento,conta,conta_tipo\r\n"
            + "A,1,2026-03-01,pix,Nubank,corrente\r\n"
            + "B,2,2026-03-02,credito,Nubank,poupanca\r\n"
        
        try Importacao.gravar(try Importacao.ler([("d.csv", texto)], fuso: fuso), em: container.mainContext)
        
        let tipos = Set(try container.mainContext.fetch(FetchDescriptor<Conta>()).map(\.tipo))
        #expect(tipos == [.corrente, .poupanca])
    }
    
    @Test func tipoDesconhecidoEhGuardadoComoVeio() throws {
        let container = try Banco.emMemoria()
        let texto = "descricao,valor,data,forma_pagamento,conta,conta_tipo\r\nA,1,2026-03-01,pix,Cripto,criptomoeda\r\n"
        
        try Importacao.gravar(try Importacao.ler([("d.csv", texto)], fuso: fuso), em: container.mainContext)
        
        let conta = try #require(try container.mainContext.fetch(FetchDescriptor<Conta>()).first)
        #expect(conta.tipoRaw == "criptomoeda")
        #expect(conta.tipo == .outra)
    }
    
    @Test func contaNaPlanilhaDoExcel() throws {
        let texto = "descricao;valor;data;forma_pagamento;conta\r\nCafé;8,50;03/11/2026;pix;Carteira\r\n"
        let despesa = try #require(try Importacao.ler([("d.csv", texto)], fuso: fuso).despesas.first)
        
        #expect(despesa.conta == Importacao.ContaLida(nome: "Carteira", tipo: nil))
    }
}
