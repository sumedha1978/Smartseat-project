import MaintenanceItemCard from "./MaintenanceItemCard";

export default function MaintenanceGrid({ items }) {
  const itemsArray = Array.isArray(items) ? items : [];

  if (!itemsArray.length) {
    return null;
  }

  return (
    <div className="w-full overflow-hidden">
      <div className="grid grid-cols-5 gap-4 w-full">
        {itemsArray.slice(0, 5).map((item, index) => (
          <div key={index} className="w-full min-w-0">
            <MaintenanceItemCard item={item} />
          </div>
        ))}
      </div>
    </div>
  );
}