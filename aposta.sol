// SPDX-License-Identifier: GPL-3.0
//precisa de license???????? da waring sem
pragma solidity >=0.4.16 <0.10.0;

//implementei com dois jogadores (foi o que eu entendi)
//com collateral

contract Aposta {
    struct jogador {
        address endereco;
        bool collateralNoContrato;
    }

    uint valor;
    uint porcentagemCollateral;
    jogador jogadorUm;
    jogador jogadorDois;
    bool apostaFinalizada;

    constructor (uint quantia, uint porcentagem) {
        require (porcentagem > 0 && porcentagem <= 100, "A porcentagem precisa ser um numero entre 0 e 100!");
        porcentagemCollateral = porcentagem;
        valor = quantia;
        jogadorUm.collateralNoContrato = false;
        jogadorUm.endereco = msg.sender;
        jogadorDois.collateralNoContrato = false;
        jogadorDois.endereco = address(0);
        apostaFinalizada = false;

    }

    function pagarCollateral(uint pagarQuem) public payable{
        require (!apostaFinalizada, "Nao tem como pagar o collateral depois da finalizacao da aposta");
        require (pagarQuem == 1 || pagarQuem == 2, "A aposta so tem o jogador 1 e o jogador 2!");
        require (msg.value == (valor * porcentagemCollateral) / 100, "Valor errado de collateral");

        if (pagarQuem == 1) {
            require (!jogadorUm.collateralNoContrato, "O collateral desse jogador ja foi pago!");
            jogadorUm.collateralNoContrato = true;
        } else {
            require (!jogadorDois.collateralNoContrato, "O collateral desse jogador ja foi pago!");
            jogadorDois.collateralNoContrato = true;
        }
    }
}
