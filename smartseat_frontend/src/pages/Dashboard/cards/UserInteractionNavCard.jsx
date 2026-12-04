import { Users } from "lucide-react";
import QuickNavCard from "./QuickNavCard";

export default function UserInteractionNavCard({ onClick }) {
  return (
    <QuickNavCard
      icon={Users}
      label="User Interaction"
      subtitle="Insights"
      bg="purple-600"
      onClick={onClick}
    />
  );
}
