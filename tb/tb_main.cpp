#include <iostream>
#include <iomanip>
#include <cstdint>
#include <vector>
#include <random>
#include <cstdlib>
#include <verilated.h>
#include <verilated_vcd_c.h>
#include "Vequ.h"

static const int16_t GAIN_LOW  = 16384;
static const int16_t GAIN_HIGH = 16384;

static const int16_t LUT_LOW[16] = {
    -16384, -8574, -1240,  6570,
     -8574,  -764,  6570, 14380,
    -15382, -7572,  -238,  7572,
     -7572,   238,  7572, 15382
};


static const int16_t LUT_HIGH[16] = {
         0, -7810, 17624,  9814,
     -7810,-15620,  9814,  2004,
     -1002, -8812, 16622,  8812,
     -8812,-16622,  8812,  1002
};

static const int32_t COEFF_LOW[5] = {
    1002, 7810, 15144, 7810, 1002
};

static const int32_t COEFF_HIGH[5] = {
    -1002, -7810, 17624, -7810, -1002
};


static vluint64_t main_time = 0;

void tick(Vequ* top, VerilatedVcdC* tfp)
{
    top->clk = 0;
    top->eval();

    if (tfp)
        tfp->dump(main_time);

    main_time++;

    top->clk = 1;
    top->eval();

    if (tfp)
        tfp->dump(main_time);

    main_time++;

    top->clk = 0;
    top->eval();

    if (tfp)
        tfp->dump(main_time);

    main_time++;
}


int64_t arithmetic_shift_30(int64_t value)
{
    const int64_t divisor = (1LL << 30);

    if (value >= 0)
        return value / divisor;

    return -((-value + divisor - 1) / divisor);
}

int16_t saturate_q15(int64_t value)
{
    if (value > 32767)
        return 32767;

    if (value < -32768)
        return -32768;

    return static_cast<int16_t>(value);
}


int16_t calculate_reference(
    const std::vector<int16_t>& samples,
    int16_t gain_low,
    int16_t gain_high
)
{
    int64_t low_acc = 0;
    int64_t high_acc = 0;


    for (int i = 0; i < 5; i++)
    {
        if (i < static_cast<int>(samples.size()))
        {
            low_acc +=
                static_cast<int64_t>(COEFF_LOW[i]) * samples[i];

            high_acc +=
                static_cast<int64_t>(COEFF_HIGH[i]) * samples[i];
        }
    }

    int64_t low_scaled =
        low_acc * static_cast<int64_t>(gain_low);

    int64_t high_scaled =
        high_acc * static_cast<int64_t>(gain_high);

    int64_t sum_scaled = low_scaled + high_scaled;

    int64_t result = arithmetic_shift_30(sum_scaled);

    return saturate_q15(result);
}


int16_t calculate_complementary_reference(
    const std::vector<int16_t>& samples
)
{

    if (samples.size() < 3)
        return 0;

    int32_t delayed_sample = samples[2];

    int32_t result;

    if (delayed_sample >= 0)
        result = delayed_sample / 2;
    else
        result = -((-delayed_sample + 1) / 2);

    return saturate_q15(result);
}


void load_luts(Vequ* top)
{
    for (int i = 0; i < 16; i++)
    {
        top->lut_low[i] =
            static_cast<uint16_t>(LUT_LOW[i]);

        top->lut_high[i] =
            static_cast<uint16_t>(LUT_HIGH[i]);
    }
}


void reset_dut(Vequ* top, VerilatedVcdC* tfp)
{
    top->clk = 0;
    top->reset = 1;
    top->data_in = 0;

    top->gain_low = GAIN_LOW;
    top->gain_high = GAIN_HIGH;

    load_luts(top);

    tick(top, tfp);
    tick(top, tfp);
    tick(top, tfp);

    top->reset = 0;

    tick(top, tfp);
}

bool process_sample(
    Vequ* top,
    VerilatedVcdC* tfp,
    int16_t input_sample,
    int16_t expected,
    int16_t expected_complementary,
    int test_number
)
{
    top->data_in =
        static_cast<uint16_t>(input_sample);

    top->gain_low = GAIN_LOW;
    top->gain_high = GAIN_HIGH;

    tick(top, tfp);

    bool valid_found = false;

    for (int cycle = 0; cycle < 10; cycle++)
    {
        if (top->sample_valid)
        {
            valid_found = true;
            break;
        }

        tick(top, tfp);
    }

    if (!valid_found)
    {
        std::cout
            << "ERROR: sample_valid timeout, test "
            << test_number
            << std::endl;

        return false;
    }

    int16_t actual =
        static_cast<int16_t>(top->sample_out);

    bool passed = (actual == expected);

    std::cout
        << "Test " << std::setw(3) << test_number
        << " | IN = " << std::setw(7) << input_sample
        << " | EXPECTED = " << std::setw(7) << expected
        << " | ACTUAL = " << std::setw(7) << actual
        << " | DELAY_REF = " << std::setw(7)
        << expected_complementary
        << " | "
        << (passed ? "PASS" : "FAIL")
        << std::endl;

    if (actual != expected_complementary)
    {
        int difference =
            static_cast<int>(actual) -
            static_cast<int>(expected_complementary);

        if (difference < 0)
            difference = -difference;

        if (difference > 1)
        {
            std::cout
                << "WARNING: complementary mismatch, "
                << "difference = " << difference
                << std::endl;
        }
    }

    tick(top, tfp);

    return passed;
}
int main(int argc, char** argv)
{
    Verilated::commandArgs(argc, argv);

    Verilated::traceEverOn(true);

    Vequ* top = new Vequ;

    VerilatedVcdC* tfp = new VerilatedVcdC;

    top->trace(tfp, 99);
    tfp->open("equ_trace.vcd");

    std::cout << "========================================" << std::endl;
    std::cout << "          TWO-BAND EQU TEST              " << std::endl;
    std::cout << "========================================" << std::endl;

    std::cout
        << "GAIN_LOW  = " << GAIN_LOW
        << " (0.5)" << std::endl;

    std::cout
        << "GAIN_HIGH = " << GAIN_HIGH
        << " (0.5)" << std::endl;

    std::cout << "========================================" << std::endl;

    reset_dut(top, tfp);

    int passed = 0;
    int failed = 0;
    int test_number = 0;

    std::vector<int16_t> history;
    std::vector<int16_t> input_samples = {
        0,
        1000,
        2000,
        3000,
        4000,
        5000,
        10000,
        20000,
        32767,
        -32768,
        -20000,
        -10000,
        -5000,
        -1000,
        0,
        1000,
        -1000,
        0,
        32767,
        -32768
    };

    // Случайные отсчёты
    std::mt19937 rng(12345);

    std::uniform_int_distribution<int> dist(
        -32768, 32767
    );

    for (int i = 0; i < 100; i++)
    {
        input_samples.push_back(
            static_cast<int16_t>(dist(rng))
        );
    }

    for (size_t n = 0; n < input_samples.size(); n++)
    {
        int16_t input_sample = input_samples[n];

        history.insert(history.begin(), input_sample);

        if (history.size() > 5)
            history.pop_back();
        int16_t expected = calculate_reference(
            history,
            GAIN_LOW,
            GAIN_HIGH
        );

        int16_t expected_complementary =
            calculate_complementary_reference(history);

        test_number++;

        bool ok = process_sample(
            top,
            tfp,
            input_sample,
            expected,
            expected_complementary,
            test_number
        );

        if (ok)
            passed++;
        else
            failed++;
    }

    std::cout << std::endl;

    std::cout << "========================================" << std::endl;
    std::cout << "              TEST SUMMARY              " << std::endl;
    std::cout << "========================================" << std::endl;

    std::cout
        << "Total tests : " << test_number << std::endl;

    std::cout
        << "Passed      : " << passed << std::endl;

    std::cout
        << "Failed      : " << failed << std::endl;

    std::cout << "========================================" << std::endl;

    tfp->close();

    delete tfp;
    delete top;

    return (failed == 0) ? 0 : 1;
}
