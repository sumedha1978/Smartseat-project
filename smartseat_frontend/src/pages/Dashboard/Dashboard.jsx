import { useEffect, useState, useCallback } from "react";
import { Button } from "../../components/ui/button";
import { RefreshCw } from "lucide-react";
import { cn } from "../../components/ui/utils";

import EcuConnectivityCard from "./cards/EcuConnectivityCard";
import PowerVoltageCard from "./cards/VoltageCard";
import ComfortUsageBarCard from "./cards/ComfortUsageBarCard";
import ComfortUsageTrendCard from "./cards/ComfortUsageTrendCard";
import MTBFCard from "./cards/MTBFCard";
import MaintenanceItemCard from "./cards/MaintenanceItemCard";
import OverallComfortRatingCard from "./cards/ComfortCard";

import { useRealtimeData } from "../../services/useWebSocket";
import SeatDataService from "../../services/seatdata";
import SeatStatsService from "../../services/seatstatsservice";
import ComfortService from "../../services/comfort";
import { maintenanceData } from "./data";

export default function MainDashboardPage() {
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [maintenanceSummary, setMaintenanceSummary] = useState(null);
  const [comfortUsageTrend, setComfortUsageTrend] = useState([]);
  const [comfortUsage, setComfortUsage] = useState([]);
  const [maintenanceLoading, setMaintenanceLoading] = useState(true);
  const [comfortData, setComfortData] = useState(null);
  const [trendOffset, setTrendOffset] = useState(0);

  // ── WebSocket with polling fallback for ECU connectivity ──
  const connectivityFetcher = useCallback(
    () => SeatDataService.getConnectivitySummary(),
    []
  );
  const { data: ecuConnectivity } = useRealtimeData({
    wsTopic: "/ws/seatdata/connectivity",
    fetchFn: connectivityFetcher,
    pollInterval: 10000,
  });

  // ── Fetch data independently to prevent slow endpoints from blocking others ──
  const fetchAllData = useCallback(() => {
    setMaintenanceLoading(true);

    SeatStatsService.getFleetMaintenanceSummary()
      .then((maintenanceRes) => {
        setMaintenanceSummary([
          { name: "Normal Components", count: maintenanceRes.normalCount, type: "normal" },
          { name: "Warning Components", count: maintenanceRes.warningCount, type: "warning" },
          { name: "Critical Components", count: maintenanceRes.criticalCount, type: "critical" },
          { name: "Total Seats", count: maintenanceRes.totalSeats, type: "normal" },
          { name: "Total Components", count: maintenanceRes.totalComponents, type: "normal" },
        ]);
      })
      .catch((err) => {
        console.error("Maintenance fetch error:", err);
        setMaintenanceSummary(maintenanceData);
      })
      .finally(() => setMaintenanceLoading(false));



    SeatStatsService.getOverallComfortUsage()
      .then((usageRes) => {
        setComfortUsage([
          { name: "Heater", value: usageRes.heater, color: "#f97316" },
          { name: "Fan", value: usageRes.fan, color: "#3b82f6" },
          { name: "Lumbar", value: usageRes.lumbar, color: "#14b8a6" },
          { name: "Suspension", value: usageRes.suspension, color: "#8b5cf6" },
        ]);
      })
      .catch((err) => console.error("Usage fetch error:", err));

    // Personalization-based comfort (reflects how well live seats match each
    // user's LATEST personalization; returns INACTIVE when no active session).
    ComfortService.getOverall()
      .then(setComfortData)
      .catch((err) => console.error("Comfort fetch error:", err));
  }, []);

  useEffect(() => {
    fetchAllData();
  }, [fetchAllData]);

  useEffect(() => {
    SeatStatsService.getComfortUsageTrend(trendOffset)
      .then(setComfortUsageTrend)
      .catch((err) => console.error("Trend fetch error:", err));
  }, [trendOffset]);

  // ── Refresh actually re-fetches data now ──
  const handleRefresh = useCallback(() => {
    setIsRefreshing(true);
    fetchAllData().finally(() => setIsRefreshing(false));
  }, [fetchAllData]);

  return (
    <div className="space-y-6 pb-12">
      {/* HEADER */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-foreground">Smart Seating Systems Dashboard</h1>
          <p className="text-muted-foreground mt-1">
            Comprehensive monitoring and analytics
          </p>
        </div>

        <Button variant="outline" size="sm" onClick={handleRefresh}>
          <RefreshCw
            className={cn("h-4 w-4 mr-2", isRefreshing && "animate-spin")}
          />
          Refresh
        </Button>
      </div>

      {/* SYSTEM HEALTH */}
      <section className="space-y-4">
        <h2 className="text-foreground flex items-center gap-2">
          System Health
        </h2>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
          <EcuConnectivityCard seatData={ecuConnectivity} />
          <PowerVoltageCard />
        </div>
      </section>

      {/* COMFORT & USAGE */}
      <section className="space-y-4">
        <h2 className="text-foreground flex items-center gap-2">
          Comfort &amp; Usage
        </h2>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
          <ComfortUsageBarCard data={comfortUsage} />
          <ComfortUsageTrendCard 
            data={comfortUsageTrend} 
            offset={trendOffset} 
            onOffsetChange={setTrendOffset} 
          />
        </div>
      </section>

      {/* MAINTENANCE */}
      {maintenanceSummary && (
        <section className="space-y-4">
          <h2 className="text-foreground flex items-center gap-2">
            Maintenance Overview
          </h2>
          <div className="flex gap-4 overflow-x-auto pb-2">
            {maintenanceSummary.map((item, index) => (
              <MaintenanceItemCard key={index} item={item} />
            ))}
          </div>
        </section>
      )}

      {/* RELIABILITY & COMFORT INSIGHTS */}
      <section className="space-y-4">
        <h2 className="text-foreground flex items-center gap-2">
          Reliability &amp; Comfort Insights
        </h2>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <OverallComfortRatingCard data={comfortData} />
          <MTBFCard />
        </div>
      </section>
    </div>
  );
}