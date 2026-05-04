package co.wompi.runners;

import com.intuit.karate.junit5.Karate;

public class WompiRunner {

    @Karate.Test
    Karate runAll() {
        return Karate.run("classpath:co/wompi/transactions/nequi-transactions.feature");
    }
}