package model;

import java.util.ArrayList;
import java.util.List;

// Pembawa data untuk halaman Sales Analytics
public class SalesStats {

    // 30 hari terkini dan 30 hari sebelumnya (untuk anak panah naik/turun)
    public double revenue, revenuePrev;
    public int orders, ordersPrev;
    public double avgOrder, avgOrderPrev;
    public double repeatRate, repeatRatePrev;     // peratus 0 hingga 100

    // Revenue 14 hari lepas
    public List<String> trendLabels = new ArrayList<>();
    public List<Double> trendValues = new ArrayList<>();

    // Bouquet paling laris bulan ni
    public List<String> topLabels = new ArrayList<>();
    public List<Integer> topValues = new ArrayList<>();
}