import { Wrench } from "lucide-react";
import QuickNavCard from "./QuickNavCard";

export default function MaintenanceNavCard({ onClick }) {
  return (
    <QuickNavCard
      icon={Wrench}
      label="Maintenance"
      subtitle="Predictive KPIs"
      bg="amber-600"
      onClick={onClick}
    />
  );
}
