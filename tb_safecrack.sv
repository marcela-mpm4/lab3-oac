// =============================================================
//  Testbench — tb_safecrack.sv
//  Simulação da FSM SafeCrack no ModelSim
//
//  Testes realizados:
//    1. Sequência CORRETA:  Azul → Amarelo → Amarelo → Vermelho
//    2. Sequência ERRADA:   Azul → Verde → (reset implícito da FSM)
//    3. Dois botões simultâneos (input inválido)
//    4. Confirmação de reset assíncrono (reset_l = 0)
// =============================================================

`timescale 1ns/1ps

module tb_safecrack;

    // ---------------------------------------------------------
    // Sinais do DUT (Device Under Test)
    // ---------------------------------------------------------
    logic       clk;
    logic       reset_l;
    logic [3:0] btn;
    logic       unlock;

    // ---------------------------------------------------------
    // Instância do módulo safecrack
    // ---------------------------------------------------------
    safecrack dut (
        .clk     (clk),
        .reset_l (reset_l),
        .btn     (btn),
        .unlock  (unlock)
    );

    // ---------------------------------------------------------
    // Gerador de clock — período de 10 ns (100 MHz)
    // ---------------------------------------------------------
    initial clk = 0;
    always #5 clk = ~clk;

    // ---------------------------------------------------------
    // Tarefa auxiliar: pressiona um botão por 1 ciclo de clock
    // Simula o comportamento de pressionar e soltar rapidamente
    // ---------------------------------------------------------
    task press_button(input logic [3:0] b);
        @(negedge clk);        // espera borda de descida para estabilidade
        btn = b;               // pressiona
        @(negedge clk);
        btn = 4'b0000;         // solta
        @(negedge clk);        // ciclo extra para o sistema reagir
    endtask

    // ---------------------------------------------------------
    // Sequência principal de testes
    // ---------------------------------------------------------
    initial begin
        // Configura monitoramento contínuo no console
        $monitor("t=%0t | reset_l=%b | btn=%b | btn_pulse=%b | state=%s | unlock=%b",
                 $time, reset_l, btn, dut.btn_pulse, dut.state.name(), unlock);

        // === Inicialização ===
        btn     = 4'b0000;
        reset_l = 0;          // aplica reset assíncrono
        repeat(3) @(posedge clk);
        reset_l = 1;          // libera reset
        repeat(2) @(posedge clk);

        // =================================================
        // TESTE 1: Sequência CORRETA
        // Esperado: unlock = 1 ao final
        // =================================================
        $display("\n========== TESTE 1: Sequência Correta ==========");
        $display("Pressiona: Azul → Amarelo → Amarelo → Vermelho");

        press_button(4'b0001);  // Azul    — espera S1
        press_button(4'b0010);  // Amarelo — espera S2
        press_button(4'b0010);  // Amarelo — espera S3
        press_button(4'b0100);  // Vermelho — espera UNLOCKED

        repeat(2) @(posedge clk);

        if (unlock === 1'b1)
            $display(">>> PASSOU: unlock = 1. Cofre aberto!");
        else
            $display(">>> FALHOU: unlock = %b (esperado 1)", unlock);

        // =================================================
        // TESTE 2: Reset assíncrono após desbloqueio
        // Esperado: unlock = 0 e FSM volta a IDLE
        // =================================================
        $display("\n========== TESTE 2: Reset Assíncrono ==========");
        reset_l = 0;
        #3;                    // reset não precisa esperar clock (assíncrono)

        if (unlock === 1'b0)
            $display(">>> PASSOU: unlock = 0 imediatamente após reset_l=0");
        else
            $display(">>> FALHOU: unlock = %b (esperado 0)", unlock);

        reset_l = 1;
        repeat(2) @(posedge clk);

        // =================================================
        // TESTE 3: Sequência ERRADA (Azul → Verde → ...)
        // Verde é inválido em S1 — FSM deve voltar a IDLE
        // =================================================
        $display("\n========== TESTE 3: Sequência Errada ==========");
        $display("Pressiona: Azul → Verde (errado) → tenta Amarelo → ...");

        press_button(4'b0001);  // Azul  — avança para S1
        press_button(4'b1000);  // Verde — ERRADO, volta a IDLE

        repeat(2) @(posedge clk);

        if (unlock === 1'b0)
            $display(">>> PASSOU: FSM voltou a IDLE, unlock = 0");
        else
            $display(">>> FALHOU: unlock = %b (esperado 0 após erro)", unlock);

        // Tenta continuar a sequência depois do erro — não deve abrir
        press_button(4'b0010);  // Amarelo após reset da FSM
        press_button(4'b0100);  // Vermelho sem sequência completa

        repeat(2) @(posedge clk);

        if (unlock === 1'b0)
            $display(">>> PASSOU: Sem unlock com sequência incompleta");
        else
            $display(">>> FALHOU: unlock = %b (não deveria abrir)", unlock);

        // =================================================
        // TESTE 4: Dois botões simultâneos (entrada inválida)
        // =================================================
        $display("\n========== TESTE 4: Dois Botões Simultâneos ==========");
        $display("Pressiona: Azul → Azul+Amarelo juntos → deve voltar IDLE");

        press_button(4'b0001);  // Azul — avança para S1
        press_button(4'b0011);  // Azul + Amarelo simultâneos — INVÁLIDO

        repeat(2) @(posedge clk);

        if (unlock === 1'b0)
            $display(">>> PASSOU: Entrada inválida descartada, FSM em IDLE");
        else
            $display(">>> FALHOU: unlock = %b (não deveria avançar)", unlock);

        // =================================================
        // TESTE 5: Sequência correta completa (segunda vez)
        // =================================================
        $display("\n========== TESTE 5: Segunda Abertura Completa ==========");

        press_button(4'b0001);  // Azul
        press_button(4'b0010);  // Amarelo
        press_button(4'b0010);  // Amarelo
        press_button(4'b0100);  // Vermelho

        repeat(2) @(posedge clk);

        if (unlock === 1'b1)
            $display(">>> PASSOU: Cofre aberto novamente!");
        else
            $display(">>> FALHOU: unlock = %b", unlock);

        // Finaliza simulação
        $display("\n========== Simulação Concluída ==========\n");
        $finish;
    end

    // ---------------------------------------------------------
    // Dump de ondas para visualização no GTKWave / ModelSim
    // ---------------------------------------------------------
    initial begin
        $dumpfile("tb_safecrack.vcd");
        $dumpvars(0, tb_safecrack);
    end

endmodule
